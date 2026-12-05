import SwiftUI

enum SortOption: String, CaseIterable, Identifiable {
    case dailyCost = "日均成本"
    case price = "价格"
    case days = "使用天数"
    case name = "名称"

    var id: String { rawValue }
}

struct ContentView: View {
    @EnvironmentObject private var store: ItemStore
    @State private var searchText = ""
    @State private var selectedCategory: ItemCategory?
    @State private var sort: SortOption = .dailyCost
    @State private var showingAdd = false
    @State private var editingItem: GuiwuItem?
    @State private var itemToDelete: GuiwuItem?
    @State private var showingDeleteConfirm = false

    private var filteredItems: [GuiwuItem] {
        var list = store.items
        if let cat = selectedCategory {
            list = list.filter { $0.category == cat }
        }
        if !searchText.isEmpty {
            list = list.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        switch sort {
        case .dailyCost:
            list.sort { $0.dailyCost > $1.dailyCost }
        case .price:
            list.sort { $0.price > $1.price }
        case .days:
            list.sort { $0.daysHeld > $1.daysHeld }
        case .name:
            list.sort { $0.name.localizedCompare($1.name) == .orderedAscending }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                summaryCard
                categoryChips
                if store.items.isEmpty {
                    emptyState
                } else if filteredItems.isEmpty {
                    Text("没有符合条件的物品")
                        .foregroundStyle(.secondary)
                        .padding(.top, 60)
                } else {
                    List {
                        ForEach(filteredItems) { item in
                            ItemRow(item: item)
                                .contentShape(Rectangle())
                                .onTapGesture { editingItem = item }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        itemToDelete = item
                                        showingDeleteConfirm = true
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("归物")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "搜索物品")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("排序", selection: $sort) {
                            ForEach(SortOption.allCases) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                    } label: {
                        Label("排序", systemImage: "arrow.up.arrow.down")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) {
                ItemFormView(item: nil)
            }
            .sheet(item: $editingItem) { item in
                ItemFormView(item: item)
            }
            .alert("删除这件物品？", isPresented: $showingDeleteConfirm, presenting: itemToDelete) { item in
                Button("删除", role: .destructive) {
                    store.delete(item)
                }
                Button("取消", role: .cancel) {}
            } message: { item in
                Text("将删除「\(item.name)」，此操作不可恢复。")
            }
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("共 \(store.items.count) 件物品")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
            }
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("总资产")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                    Text("¥\(store.totalAssets, specifier: "%.2f")")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                }
                Spacer()
                Divider()
                    .background(.white.opacity(0.5))
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("日均成本")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                    Text("¥\(store.totalDailyCost, specifier: "%.2f")/天")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                }
            }
        }
        .padding()
        .background(Color.blue)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "全部", selected: selectedCategory == nil) {
                    selectedCategory = nil
                }
                ForEach(ItemCategory.allCases) { category in
                    chip(title: "\(category.icon) \(category.rawValue)", selected: selectedCategory == category) {
                        selectedCategory = category
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
    }

    private func chip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? Color.blue : Color(.systemGray5))
                .foregroundStyle(selected ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Text("📦")
                .font(.system(size: 56))
            Text("还没有物品")
                .font(.headline)
            Text("点右上角 + 添加第一件物品，\n价格和买入日期填好，日均成本自动算。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                showingAdd = true
            } label: {
                Text("添加第一件物品")
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.blue)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
        }
        .padding(.top, 80)
    }
}

struct ItemRow: View {
    let item: GuiwuItem

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    var body: some View {
        HStack(spacing: 12) {
            Text(item.category.icon)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                    .lineLimit(1)
                Text("¥\(item.price, specifier: "%.2f")  ·  ¥\(item.dailyCost, specifier: "%.2f")/天")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(Self.dateFormatter.string(from: item.purchaseDate)) 购入")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(item.daysHeld)天")
                    .font(.title3)
                    .fontWeight(.semibold)
            }
        }
        .padding(.vertical, 4)
    }
}
