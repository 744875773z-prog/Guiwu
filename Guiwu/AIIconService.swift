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
    private func endpoint(for provider: AIProvider) -> (model: String, baseURL: String?)? {
        switch provider {
        case .gemini:
            return (provider.defaultModel, nil)
        case .custom:
            let base = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let model = customModel.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !base.isEmpty, !model.isEmpty else { return nil }
            return (model, base)
        default:
            return (provider.defaultModel, provider.baseURL)
        }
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
