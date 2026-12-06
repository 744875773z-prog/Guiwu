import Foundation
import SwiftUI

/// Built-in AI icon generation, multi-provider.
///
/// The user picks a provider in the 我的 page and pastes that provider's
/// OWN API key. Each provider's key is stored only on-device in the iOS
/// Keychain (one entry per provider) and is sent only to that provider's
/// API. Nothing else in the app uses the network at all.
///
/// Providers (all image generation, prompt = item name + category):
/// - Gemini: native generateContent, model gemini-2.5-flash-image.
///   Image comes back as base64 in candidates[0].content.parts[].inlineData.data.
/// - OpenAI / 豆包 Seedream / 通义万相 / 自定义: OpenAI-compatible
///   POST {baseURL}/images/generations with a Bearer key. The image comes
///   back as data[0].b64_json (or a data[0].url, which is then downloaded).
///   Defaults: OpenAI gpt-image-1, 豆包 doubao-seedream-4-0-250828 (Ark),
///   万相 wanx2.1-t2i-turbo (DashScope compatible mode).
/// Generated PNGs are saved under Documents/icons/{item-id}.png and override
/// the built-in keyword icon. Without a key, or when generation fails, the
/// app keeps using the offline keyword auto-icon + first-character fallback.
/// Failures surface as a one-line error in the UI; they never crash the app
/// and never silently pretend the icon changed.
///
/// Auto-detect (v1.0.4): "刷新可用模型" calls each provider's real
/// models-list endpoint with the stored key (Gemini GET /v1beta/models,
/// OpenAI-compatible GET {baseURL}/models), sorts image-capable models
/// first, caches the list on-device for offline picking, and saves the
/// picked model per provider for generation. 豆包 Ark has no documented
/// /models endpoint, so a 404 there falls back to the default model.
enum AIProvider: String, CaseIterable, Identifiable {
    case gemini = "Gemini"
    case openai = "OpenAI"
    case doubao = "豆包 Seedream"
    case wanxiang = "通义万相"
    case custom = "自定义接口"

    var id: String { rawValue }

    /// Default model for this provider.
    var defaultModel: String {
        switch self {
        case .gemini: return "gemini-2.5-flash-image"
        case .openai: return "gpt-image-1"
        case .doubao: return "doubao-seedream-4-0-250828"
        case .wanxiang: return "wanx2.1-t2i-turbo"
        case .custom: return ""
        }
    }

    /// Where to get a key, shown as a one-line hint in the UI.
    var keyHint: String {
        switch self {
        case .gemini: return "Google AI Studio 免费申请：aistudio.google.com"
        case .openai: return "platform.openai.com 付费 Key"
        case .doubao: return "火山引擎控制台申请 Ark API Key"
        case .wanxiang: return "阿里云百炼控制台申请 DashScope Key"
        case .custom: return "填入你的 OpenAI 兼容接口 Key"
        }
    }

    /// OpenAI-compatible base URL. Nil for Gemini (native endpoint).
    var baseURL: String? {
        switch self {
        case .gemini: return nil
        case .openai: return "https://api.openai.com/v1"
        case .doubao: return "https://ark.cn-beijing.volces.com/api/v3"
        case .wanxiang: return "https://dashscope.aliyuncs.com/compatible-mode/v1"
        case .custom: return nil
        }
    }
}

final class AIIconService: ObservableObject {
    static let shared = AIIconService()

    /// Item IDs that already have a generated AI icon on disk.
    @Published private(set) var generatedIDs: Set<UUID> = []
    /// Item IDs currently being generated (drives loading spinners).
    @Published private(set) var generatingIDs: Set<UUID> = []
    /// Last failure, shown as a one-line toast in the UI. Nil = no error.
    @Published var lastError: String?
    /// Models returned by the last "刷新可用模型" for the current provider,
    /// image-capable models first. Cached on-device (see loadCachedModels).
    @Published private(set) var detectedModels: [String] = []
    /// When the list above was last refreshed successfully. Nil = never.
    @Published private(set) var detectedAt: Date?
    /// True while a models-list request is in flight.
    @Published private(set) var detecting = false
    /// Last models-list failure, shown as one line in the UI. Nil = no error.
    @Published var detectError: String?
    /// Currently selected provider, persisted on-device.
    @Published var provider: AIProvider {
        didSet { UserDefaults.standard.set(provider.rawValue, forKey: "ai.provider") }
    }

    private let keychainService = "com.madao.guiwu.ai"

    private init() {
        if let raw = UserDefaults.standard.string(forKey: "ai.provider"),
           let saved = AIProvider(rawValue: raw) {
            provider = saved
        } else {
            provider = .gemini
        }
        refreshGeneratedIDs()
        loadCachedModels(for: provider)
    }

    // MARK: - Keys (Keychain, one entry per provider, never in guiwu.json / logs)

    func apiKey(for provider: AIProvider) -> String? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: "apiKey.\(providerKey(provider))",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8),
              !key.isEmpty else { return nil }
        return key
    }

    func saveKey(_ key: String, for provider: AIProvider) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: "apiKey.\(providerKey(provider))",
        ]
        if trimmed.isEmpty {
            SecItemDelete(query as CFDictionary)
            return
        }
        let data = Data(trimmed.utf8)
        let attributes: [String: Any] = [kSecValueData as String: data]
        if SecItemUpdate(query as CFDictionary, attributes as CFDictionary) != errSecSuccess {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }

    private func providerKey(_ provider: AIProvider) -> String {
        switch provider {
        case .gemini: return "gemini"
        case .openai: return "openai"
        case .doubao: return "doubao"
        case .wanxiang: return "wanxiang"
        case .custom: return "custom"
        }
    }

    // Custom provider settings (UserDefaults, on-device only).
    var customBaseURL: String {
        get { UserDefaults.standard.string(forKey: "ai.custom.baseURL") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "ai.custom.baseURL") }
    }

    var customModel: String {
        get { UserDefaults.standard.string(forKey: "ai.custom.model") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "ai.custom.model") }
    }

    /// Effective model + base URL for the selected provider.
    /// Uses the model the user picked from the auto-detected list
    /// (or the built-in default when nothing was picked yet).
    private func endpoint(for provider: AIProvider) -> (model: String, baseURL: String?)? {
        switch provider {
        case .gemini:
            return (selectedModel(for: .gemini), nil)
        case .custom:
            let base = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let model = customModel.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !base.isEmpty, !model.isEmpty else { return nil }
            return (model, base)
        default:
            return (selectedModel(for: provider), provider.baseURL)
        }
    }

    // MARK: - Model selection (picked from the auto-detected list)

    /// Model actually used for generation: the picked one, else the default.
    /// For the custom provider this is the model name typed in the UI.
    func selectedModel(for provider: AIProvider) -> String {
        if provider == .custom {
            return customModel.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return UserDefaults.standard.string(forKey: "ai.model.\(providerKey(provider))")
            ?? provider.defaultModel
    }

    func saveSelectedModel(_ model: String, for provider: AIProvider) {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        if provider == .custom {
            customModel = trimmed
            return
        }
        UserDefaults.standard.set(trimmed, forKey: "ai.model.\(providerKey(provider))")
    }

    /// Whether a model id looks image-capable. Used to sort the detected
    /// list with drawable models first.
    static func isImageCapable(_ id: String) -> Bool {
        let lower = id.lowercased()
        return ["image", "seedream", "wanx", "gpt-image", "dall-e",
                "imagen", "flux", "stable-diffusion"].contains { lower.contains($0) }
    }

    private static func sortModels(_ ids: [String]) -> [String] {
        let unique = Array(Set(ids.filter { !$0.isEmpty }))
        return unique.sorted {
            let aImage = isImageCapable($0), bImage = isImageCapable($1)
            if aImage != bImage { return aImage }
            return $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
        }
    }

    // MARK: - Detected models cache (on-device, so the picker works offline)

    func loadCachedModels(for provider: AIProvider) {
        let key = "ai.models.\(providerKey(provider))"
        guard let data = UserDefaults.standard.data(forKey: key),
              let ids = try? JSONDecoder().decode([String].self, from: data),
              !ids.isEmpty else {
            detectedModels = []
            detectedAt = nil
            return
        }
        detectedModels = ids
        let t = UserDefaults.standard.double(forKey: "ai.modelsTime.\(providerKey(provider))")
        detectedAt = t > 0 ? Date(timeIntervalSince1970: t) : nil
    }

    private func saveCachedModels(_ ids: [String], for provider: AIProvider) {
        if let data = try? JSONEncoder().encode(ids) {
            UserDefaults.standard.set(data, forKey: "ai.models.\(providerKey(provider))")
        }
        UserDefaults.standard.set(Date().timeIntervalSince1970,
                                  forKey: "ai.modelsTime.\(providerKey(provider))")
    }

    // MARK: - Auto-detect available models (real models-list endpoint)

    /// Query the provider's real models-list endpoint with the stored key
    /// and show the result in the picker. Needs a saved key first.
    /// On failure the exact reason is shown and the previously selected
    /// model is kept — nothing is cleared. 豆包 Ark has no documented
    /// /models discovery (some clients report 404), so a 404 there falls
    /// back to the documented default model instead of failing.
    @MainActor
    func fetchModels() async {
        let provider = self.provider
        guard let key = apiKey(for: provider), !key.isEmpty else {
            detectError = "先保存 \(provider.rawValue) 的 API Key 再刷新"
            return
        }
        guard !detecting else { return }
        detecting = true
        detectError = nil
        defer { detecting = false }

        do {
            let ids: [String]
            if provider == .gemini {
                ids = try await requestGeminiModelIDs(apiKey: key)
            } else {
                let base: String
                if provider == .custom {
                    base = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
                        .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                    guard !base.isEmpty else {
                        detectError = "自定义接口缺 Base URL，先填好"
                        return
                    }
                } else {
                    base = provider.baseURL!
                }
                ids = try await requestOpenAICompatibleModelIDs(baseURL: base, apiKey: key, provider: provider)
            }
            let sorted = Self.sortModels(ids)
            guard !sorted.isEmpty else {
                detectError = "列表是空的，没拿到可用模型"
                return
            }
            detectedModels = sorted
            detectedAt = Date()
            saveCachedModels(sorted, for: provider)
            // Keep the current selection even if the list does not contain
            // it (e.g. an endpoint-specific model id); the picker adds it.
            if selectedModel(for: provider).isEmpty {
                saveSelectedModel(sorted.first ?? provider.defaultModel, for: provider)
            }
        } catch let error as AIIconError {
            // 豆包 Ark 没有公开的 /models 发现接口（常回 404）：不报错，
            // 用公开的默认模型继续工作，并把原因写清楚。
            if provider == .doubao && error.message.contains("404") {
                detectedModels = [provider.defaultModel]
                detectedAt = Date()
                detectError = "豆包接口没返回模型列表，已用默认模型 \(provider.defaultModel)"
            } else {
                detectError = error.message
            }
        } catch {
            detectError = "刷新失败：\(error.localizedDescription)"
        }
    }

    /// Gemini: GET /v1beta/models, x-goog-api-key header.
    /// Returns model ids with the "models/" prefix stripped.
    private func requestGeminiModelIDs(apiKey: String) async throws -> [String] {
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models?pageSize=100")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw AIIconError(message: Self.modelsListErrorMessage(status: (response as? HTTPURLResponse)?.statusCode ?? 0, data: data))
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let models = json["models"] as? [[String: Any]] else {
            throw AIIconError(message: "返回格式不对，没拿到模型列表")
        }
        return models.compactMap { ($0["name"] as? String)?.replacingOccurrences(of: "models/", with: "") }
    }

    /// OpenAI-compatible: GET {baseURL}/models, Bearer key.
    /// Returns data[].id. (A 404 from 豆包 Ark is handled by the caller:
    /// Ark has no documented discovery endpoint, so it falls back to
    /// the default model instead of failing.)
    private func requestOpenAICompatibleModelIDs(baseURL: String, apiKey: String, provider: AIProvider) async throws -> [String] {
        let url = URL(string: "\(baseURL)/models")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(status) else {
            throw AIIconError(message: Self.modelsListErrorMessage(status: status, data: data))
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = json["data"] as? [[String: Any]] else {
            throw AIIconError(message: "返回格式不对，没拿到模型列表")
        }
        return items.compactMap { $0["id"] as? String }
    }

    private static func modelsListErrorMessage(status: Int, data: Data) -> String {
        if status == 400 || status == 401 || status == 403 {
            return "API Key 无效或没有权限（\(status)），检查一下 Key"
        }
        if status == 404 {
            return "该服务商不支持模型列表接口（404），仍可用默认模型"
        }
        if status == 429 {
            return "请求太快被限流了，等一会儿再试"
        }
        return "刷新失败（HTTP \(status)）"
    }

    // MARK: - Icon storage: Documents/icons/{item-id}.png

    static func iconURL(for id: UUID) -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("icons").appendingPathComponent("\(id.uuidString).png")
    }

    static func hasIcon(for id: UUID) -> Bool {
        FileManager.default.fileExists(atPath: iconURL(for: id).path)
    }

    func refreshGeneratedIDs() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("icons")
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        generatedIDs = Set(files.compactMap { UUID(uuidString: $0.deletingPathExtension().lastPathComponent) })
    }

    func deleteIcon(for id: UUID) {
        try? FileManager.default.removeItem(at: Self.iconURL(for: id))
        generatedIDs.remove(id)
    }

    // MARK: - Generation

    /// Generate an AI icon for one item with the selected provider.
    /// Returns true on success. On failure sets lastError and returns false.
    @MainActor
    func generateIcon(for item: GuiwuItem) async -> Bool {
        let provider = self.provider
        guard let key = apiKey(for: provider), !key.isEmpty else {
            lastError = "先在「我的」里填入 \(provider.rawValue) 的 API Key"
            return false
        }
        guard let endpoint = endpoint(for: provider) else {
            lastError = "自定义接口缺 Base URL 或模型名，先填好"
            return false
        }
        guard !generatingIDs.contains(item.id) else { return false }
        generatingIDs.insert(item.id)
        lastError = nil
        defer { generatingIDs.remove(item.id) }

        do {
            let png: Data
            if provider == .gemini {
                png = try await requestGeminiPNG(name: item.name, category: item.category.rawValue, model: endpoint.model, apiKey: key)
            } else {
                png = try await requestOpenAICompatiblePNG(name: item.name, category: item.category.rawValue, model: endpoint.model, baseURL: endpoint.baseURL!, apiKey: key, provider: provider)
            }
            let url = Self.iconURL(for: item.id)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try png.write(to: url, options: [.atomic])
            generatedIDs.insert(item.id)
            return true
        } catch let error as AIIconError {
            lastError = error.message
            return false
        } catch {
            lastError = "生成失败：\(error.localizedDescription)"
            return false
        }
    }

    /// Generate AI icons for every item that does not have one yet.
    /// Returns (succeeded, failed). Runs sequentially to stay inside
    /// the free-tier / rate limits.
    @MainActor
    func generateAll(for items: [GuiwuItem]) async -> (succeeded: Int, failed: Int) {
        var ok = 0, bad = 0
        for item in items where !generatedIDs.contains(item.id) {
            if await generateIcon(for: item) { ok += 1 } else { bad += 1 }
        }
        return (ok, bad)
    }

    // MARK: - Gemini native endpoint

    private func requestGeminiPNG(name: String, category: String, model: String, apiKey: String) async throws -> Data {
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.timeoutInterval = 60
        let body: [String: Any] = [
            "contents": [["parts": [["text": iconPrompt(name: name, category: category)]]]],
            "generationConfig": [
                "responseModalities": ["TEXT", "IMAGE"],
                "imageConfig": ["aspectRatio": "1:1"],
            ],
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw AIIconError(message: Self.httpErrorMessage(status: (response as? HTTPURLResponse)?.statusCode ?? 0, data: data))
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let content = candidates.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]] else {
            throw AIIconError(message: "返回格式不对，没拿到图片")
        }
        for part in parts {
            if let inline = part["inlineData"] as? [String: Any],
               let b64 = inline["data"] as? String,
               let png = Data(base64Encoded: b64), !png.isEmpty {
                return png
            }
        }
        throw AIIconError(message: "模型只回了文字，没出图，再试一次")
    }

    // MARK: - OpenAI-compatible endpoint (OpenAI / 豆包 / 万相 / 自定义)

    private func requestOpenAICompatiblePNG(name: String, category: String, model: String, baseURL: String, apiKey: String, provider: AIProvider) async throws -> Data {
        let url = URL(string: "\(baseURL)/images/generations")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 120
        var body: [String: Any] = [
            "model": model,
            "prompt": iconPrompt(name: name, category: category),
            "size": "1024x1024",
        ]
        // gpt-image-1 returns base64 by default; the others take response_format.
        if provider != .openai {
            body["response_format"] = "b64_json"
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw AIIconError(message: Self.httpErrorMessage(status: (response as? HTTPURLResponse)?.statusCode ?? 0, data: data))
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = json["data"] as? [[String: Any]],
              let first = items.first else {
            throw AIIconError(message: "返回格式不对，没拿到图片")
        }
        if let b64 = first["b64_json"] as? String,
           let png = Data(base64Encoded: b64), !png.isEmpty {
            return png
        }
        if let imageURLString = first["url"] as? String,
           let imageURL = URL(string: imageURLString) {
            let (imageData, _) = try await URLSession.shared.data(from: imageURL)
            guard !imageData.isEmpty else { throw AIIconError(message: "图片下载下来是空的") }
            return imageData
        }
        throw AIIconError(message: "模型没回图片，再试一次")
    }

    private func iconPrompt(name: String, category: String) -> String {
        """
        Flat minimal colorful app icon illustration of a single \(name) (\(category)), \
        one product centered, plain very light solid background, bold simple shapes, \
        soft shadow, no text, no letters, no watermark, no logo.
        """
    }

    private static func httpErrorMessage(status: Int, data: Data) -> String {
        if status == 400 || status == 401 || status == 403 {
            return "API Key 无效或没有权限（\(status)），检查一下 Key"
        }
        if status == 429 {
            return "请求太快被限流了，等一会儿再试"
        }
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                return "生成失败：\(message)"
            }
            if let message = json["message"] as? String {
                return "生成失败：\(message)"
            }
        }
        return "生成失败（HTTP \(status)）"
    }
}

private struct AIIconError: Error {
    let message: String
}
