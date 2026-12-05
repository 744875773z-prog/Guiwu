import Foundation

final class ItemStore: ObservableObject {
    @Published var items: [GuiwuItem] = [] {
        didSet { save() }
    }

    private let fileName = "guiwu.json"

    init() {
        load()
    }

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(fileName)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        guard let decoded = try? JSONDecoder().decode([GuiwuItem].self, from: data) else { return }
        items = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    func add(_ item: GuiwuItem) {
        items.append(item)
    }

    func update(_ item: GuiwuItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx] = item
    }

    func delete(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
    }

    func delete(_ item: GuiwuItem) {
        items.removeAll { $0.id == item.id }
    }

    var totalAssets: Double {
        items.reduce(0) { $0 + $1.price }
    }

    var totalDailyCost: Double {
        items.reduce(0) { $0 + $1.dailyCost }
    }
}
