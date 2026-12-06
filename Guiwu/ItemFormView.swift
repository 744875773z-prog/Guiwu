import SwiftUI

struct ItemFormView: View {
    @EnvironmentObject private var store: ItemStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var aiIcons = AIIconService.shared

    private let existing: GuiwuItem?

    @State private var name: String
    @State private var priceText: String
    @State private var purchaseDate: Date
    @State private var category: ItemCategory
    @State private var note: String
    @State private var showingDeleteConfirm = false
    @State private var aiStatus: String?

    init(item: GuiwuItem?) {
        self.existing = item
        _name = State(initialValue: item?.name ?? "")
        _priceText = State(initialValue: item.map { String(format: "%.2f", $0.price) } ?? "")
        _purchaseDate = State(initialValue: item?.purchaseDate ?? Date())
        _category = State(initialValue: item?.category ?? .digital)
        _note = State(initialValue: item?.note ?? "")
    }

    private var priceValue: Double? {
        guard let value = Double(priceText.trimmingCharacters(in: .whitespaces)), value >= 0 else { return nil }
        return value
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && priceValue != nil
    }

    private var dailyCostPreview: Double? {
        guard let price = priceValue else { return nil }
        let days = max(Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: purchaseDate), to: Calendar.current.startOfDay(for: Date())).day ?? 0, 0)
        return price / Double(max(days, 1))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("物品") {
                    TextField("名称，例如：小米 15", text: $name)
                    TextField("价格（元）", text: $priceText)
                        .keyboardType(.decimalPad)
                    DatePicker("买入日期", selection: $purchaseDate, in: ...Date(), displayedComponents: .date)
                    Picker("分类", selection: $category) {
                        ForEach(ItemCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.sfSymbol).tag(cat)
                        }
                    }
                }
                Section("备注（可选）") {
                    TextField("备注", text: $note)
                }
                if let daily = dailyCostPreview {
                    Section {
                        HStack {
                            Text("日均成本")
                            Spacer()
                            Text("¥\(daily, specifier: "%.2f")/天")
                                .fontWeight(.semibold)
                        }
                    }
                }
                if let item = existing {
                    Section("AI 图标") {
                        HStack {
                            if aiIcons.generatedIDs.contains(item.id),
                               let uiImage = UIImage(contentsOfFile: AIIconService.iconURL(for: item.id).path) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 44, height: 44)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                ItemIconView(kind: item.iconKind, size: 44)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(aiIcons.generatedIDs.contains(item.id) ? "已用 AI 图标" : "用内置图标")
                                    .font(.subheadline)
                                Text("服务商：\(aiIcons.provider.rawValue)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                Task {
                                    aiStatus = nil
                                    let ok = await aiIcons.generateIcon(for: item)
                                    aiStatus = ok ? "生成好了" : (aiIcons.lastError ?? "生成失败")
                                }
                            } label: {
                                if aiIcons.generatingIDs.contains(item.id) {
                                    ProgressView()
                                } else {
                                    Text(aiIcons.generatedIDs.contains(item.id) ? "重新生成" : "AI 图标")
                                }
                            }
                            .disabled(aiIcons.generatingIDs.contains(item.id))
                        }
                        if let status = aiStatus {
                            Text(status)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("没有 Key 或生成失败时，继续用内置图标。Key 在「我的」里填。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if existing != nil {
                    Section {
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Text("删除这件物品")
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                    }
                }
            }
            .navigationTitle(existing == nil ? "添加物品" : "编辑物品")
            .navigationBarTitleDisplayMode(.inline)
            .alert("删除这件物品？", isPresented: $showingDeleteConfirm) {
                Button("删除", role: .destructive) {
                    if let item = existing {
                        store.delete(item)
                    }
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("此操作不可恢复。")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private func save() {
        guard let price = priceValue else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        if var item = existing {
            item.name = trimmedName
            item.price = price
            item.purchaseDate = purchaseDate
            item.category = category
            item.note = note
            store.update(item)
        } else {
            store.add(GuiwuItem(name: trimmedName, price: price, purchaseDate: purchaseDate, category: category, note: note))
        }
        dismiss()
    }
}
