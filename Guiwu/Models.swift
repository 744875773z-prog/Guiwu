import Foundation

enum ItemCategory: String, CaseIterable, Identifiable, Codable {
    case digital = "数码"
    case wearable = "穿戴"
    case audio = "耳机音频"
    case charging = "充电"
    case sports = "运动"
    case home = "居家"
    case clothing = "穿搭"
    case other = "其他"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .digital: return "📱"
        case .wearable: return "⌚️"
        case .audio: return "🎧"
        case .charging: return "🔋"
        case .sports: return "🏃"
        case .home: return "🏠"
        case .clothing: return "👕"
        case .other: return "📦"
        }
    }
}

struct GuiwuItem: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var price: Double
    var purchaseDate: Date
    var category: ItemCategory
    var note: String

    init(id: UUID = UUID(), name: String, price: Double, purchaseDate: Date, category: ItemCategory, note: String = "") {
        self.id = id
        self.name = name
        self.price = price
        self.purchaseDate = purchaseDate
        self.category = category
        self.note = note
    }

    /// Days held, from purchase date (start of day) to today. 0 on the purchase day.
    var daysHeld: Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: purchaseDate)
        let today = cal.startOfDay(for: Date())
        let days = cal.dateComponents([.day], from: start, to: today).day ?? 0
        return max(days, 0)
    }

    /// Daily cost = price / max(daysHeld, 1).
    var dailyCost: Double {
        price / Double(max(daysHeld, 1))
    }
}
