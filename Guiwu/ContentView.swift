import SwiftUI

enum SortOption: String, CaseIterable, Identifiable {
    case dailyCost = "日均成本"
    case price = "价格"
    case days = "使用天数"
    case name = "名称"

    var id: String { rawValue }
}

private enum Tab: Equatable {
    case items, mine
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
    @State private var showingFilter = false
    @State private var hideAmounts = false
    @State private var tab: Tab = .items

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

    private var activeFilterCount: Int { selectedCategory == nil ? 0 : 1 }

    var body: some View {
        VStack(spacing: 0) {
            if tab == .items {
                itemsView
            } else {
                MyView()
            }
            tabBar
        }
        .sheet(isPresented: $showingAdd) {
            ItemFormView(item: nil)
        }
        .sheet(item: $editingItem) { item in
            ItemFormView(item: item)
        }
        .sheet(isPresented: $showingFilter) {
            FilterView(selectedCategory: $selectedCategory)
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

    // MARK: - Items tab

    private var itemsView: some View {
        ScrollView {
            VStack(spacing: 12) {
                summaryCard
                categoryChips
                searchBar
                if store.items.isEmpty {
                    emptyState
                } else if filteredItems.isEmpty {
                    Text("没有符合条件的物品")
                        .foregroundStyle(.secondary)
                        .padding(.top, 60)
                } else {
                    ForEach(filteredItems) { item in
                        ItemCard(item: item, hideAmounts: hideAmounts)
                            .onTapGesture { editingItem = item }
                            .contextMenu {
                                Button(role: .destructive) {
                                    itemToDelete = item
                                    showingDeleteConfirm = true
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .background(
            LinearGradient(
                colors: [Color(red: 0.94, green: 0.97, blue: 1.0), Color(red: 0.93, green: 0.96, blue: 0.94)],
                startPoint: .top, endPoint: .bottom
            )
        )
    }

    /// Blue summary card, like the original: top row count + filter/sort,
    /// thin divider, then total assets / daily cost in big white type.
    private var summaryCard: some View {
        VStack(spacing: 0) {
            HStack {
                Text("共 \(store.items.count) 件物品")
                    .font(.headline)
                    .foregroundStyle(.white)
                Button {
                    hideAmounts.toggle()
                } label: {
                    Image(systemName: hideAmounts ? "eye.slash" : "eye")
                        .foregroundStyle(.white.opacity(0.9))
                }
                Spacer()
                Button {
                    showingFilter = true
                } label: {
                    HStack(spacing: 4) {
                        Text("筛选")
                        if activeFilterCount > 0 {
                            Text("\(activeFilterCount)")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(.white)
                                .foregroundStyle(Color.blue)
                                .clipShape(Capsule())
                        }
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.22))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                Menu {
                    Picker("排序", selection: $sort) {
                        ForEach(SortOption.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                } label: {
                    Text("排序")
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.22))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            Divider()
                .background(.white.opacity(0.4))
                .padding(.vertical, 14)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("总资产")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                    Text(hideAmounts ? "¥ ••••" : "¥\(store.totalAssets, specifier: "%.2f")")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                Spacer()
                Divider()
                    .background(.white.opacity(0.4))
                    .frame(height: 44)
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("日均成本")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                    Text(hideAmounts ? "¥ ••••/天" : "¥\(store.totalDailyCost, specifier: "%.2f")/天")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.55, blue: 1.0), Color(red: 0.1, green: 0.65, blue: 0.95)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    /// Category chips — each with its own coloured SF Symbol,
    /// tinted background when off, solid colour when selected.
    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chipButton(
                    title: "全部",
                    symbol: "square.grid.2x2.fill",
                    color: .blue,
                    selected: selectedCategory == nil
                ) {
                    selectedCategory = nil
                }
                ForEach(ItemCategory.allCases) { category in
                    chipButton(
                        title: category.rawValue,
                        symbol: category.sfSymbol,
                        color: category.color,
                        selected: selectedCategory == category
                    ) {
                        selectedCategory = category
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func chipButton(title: String, symbol: String, color: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.caption)
                Text(title)
                    .font(.subheadline)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(selected ? color : color.opacity(0.13))
            .foregroundStyle(selected ? .white : color)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var searchBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("搜索物品", text: $searchText)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            ItemIconView(kind: .box, size: 72)
            Text("还没有物品")
                .font(.headline)
            Text("点下面中间的 + 添加第一件物品，\n价格和买入日期填好，日均成本自动算。")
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
        .padding(.top, 60)
    }

    // MARK: - Bottom tab bar: 物品 / big blue + / 我的

    private var tabBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack {
                Spacer()
                tabButton(title: "物品", symbol: "house.fill", selected: tab == .items) {
                    tab = .items
                }
                Spacer()
                Button {
                    showingAdd = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.blue)
                        .clipShape(Circle())
                        .shadow(color: .blue.opacity(0.35), radius: 6, x: 0, y: 3)
                }
                .buttonStyle(.plain)
                .offset(y: -12)
                Spacer()
                tabButton(title: "我的", symbol: "face.smiling", selected: tab == .mine) {
                    tab = .mine
                }
                Spacer()
            }
            .padding(.top, 8)
            .padding(.bottom, 4)
            .background(.white)
        }
    }

    private func tabButton(title: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.title3)
                Text(title)
                    .font(.caption)
            }
            .foregroundStyle(selected ? Color.blue : Color(.systemGray))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Green item card

struct ItemCard: View {
    let item: GuiwuItem
    var hideAmounts = false

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(item.category.color.opacity(0.28))
                    .frame(width: 56, height: 56)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(item.category.color.opacity(0.4), lineWidth: 1)
                    )
                ItemIconView(kind: item.iconKind, size: 56)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(item.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(hideAmounts ? "¥ ••••  ••••/天" : "¥\(item.price, specifier: "%.2f")  ¥\(item.dailyCost, specifier: "%.2f")/天")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(alignment: .lastTextBaseline, spacing: 1) {
                Text("\(item.daysHeld)")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.primary)
                Text("天")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.6), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Filter sheet

struct FilterView: View {
    @EnvironmentObject private var store: ItemStore
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedCategory: ItemCategory?

    var body: some View {
        NavigationStack {
            List {
                filterRow(title: "全部", symbol: "square.grid.2x2.fill", color: .blue, count: store.items.count, selected: selectedCategory == nil) {
                    selectedCategory = nil
                    dismiss()
                }
                ForEach(ItemCategory.allCases) { category in
                    let count = store.items.filter { $0.category == category }.count
                    filterRow(title: category.rawValue, symbol: category.sfSymbol, color: category.color, count: count, selected: selectedCategory == category) {
                        selectedCategory = category
                        dismiss()
                    }
                }
            }
            .navigationTitle("筛选")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }

    private func filterRow(title: String, symbol: String, color: Color, count: Int, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: symbol)
                    .foregroundStyle(color)
                    .frame(width: 24)
                Text(title)
                Spacer()
                Text("\(count) 件")
                    .foregroundStyle(.secondary)
                if selected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(color)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Mine tab

struct MyView: View {
    @EnvironmentObject private var store: ItemStore
    @State private var showingClearConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Image(systemName: "face.smiling")
                        .font(.system(size: 56))
                        .foregroundStyle(Color.blue)
                    Text("我的")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("数据只存在本机，不上传")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 32)
                VStack(spacing: 0) {
                    statRow(label: "物品", value: "\(store.items.count) 件")
                    Divider().padding(.leading, 16)
                    statRow(label: "总资产", value: String(format: "¥%.2f", store.totalAssets))
                    Divider().padding(.leading, 16)
                    statRow(label: "日均成本", value: String(format: "¥%.2f/天", store.totalDailyCost))
                    Divider().padding(.leading, 16)
                    statRow(label: "版本", value: "归物 1.0.2")
                }
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(.systemGray5)))
                Button(role: .destructive) {
                    showingClearConfirm = true
                } label: {
                    Text("清空全部数据")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(store.items.isEmpty)
            }
            .padding(.horizontal, 16)
        }
        .alert("清空全部数据？", isPresented: $showingClearConfirm) {
            Button("清空", role: .destructive) {
                store.items = []
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将删除全部 \(store.items.count) 件物品，此操作不可恢复。")
        }
    }

    private func statRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
