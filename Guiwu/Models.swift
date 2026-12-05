import Foundation
import SwiftUI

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

    /// Distinct tint per category, used for chips and icon tiles.
    var color: Color {
        switch self {
        case .digital: return .blue
        case .wearable: return .orange
        case .audio: return .purple
        case .charging: return .green
        case .sports: return .red
        case .home: return .teal
        case .clothing: return .pink
        case .other: return .gray
        }
    }

    var sfSymbol: String {
        switch self {
        case .digital: return "iphone"
        case .wearable: return "applewatch"
        case .audio: return "headphones"
        case .charging: return "bolt.fill"
        case .sports: return "figure.run"
        case .home: return "house.fill"
        case .clothing: return "tshirt.fill"
        case .other: return "shippingbox.fill"
        }
    }
}

/// Which hand-drawn flat icon to show for an item.
/// Matched from the item name first, so an iPhone and an iPad
/// (both 数码) no longer share the same phone icon.
enum ItemIconKind {
    case phone, tablet, laptop, watch, band, earbuds, powerbank, camera, box

    static func forItem(name: String, category: ItemCategory) -> ItemIconKind {
        let n = name.lowercased()
        if n.contains("ipad") || n.contains("平板") { return .tablet }
        if n.contains("iphone") || n.contains("手机") || n.contains("promax") || n.contains("pro max") { return .phone }
        if n.contains("macbook") || n.contains("笔记本") || n.contains("电脑") { return .laptop }
        if n.contains("watch") || n.contains("手表") { return .watch }
        if n.contains("手环") || n.contains("band") { return .band }
        if n.contains("airpods") || n.contains("耳机") || n.contains("buds") { return .earbuds }
        if n.contains("充电宝") || n.contains("power") { return .powerbank }
        if n.contains("相机") || n.contains("insta") || n.contains("ace") || n.contains("gopro") { return .camera }
        if n.contains("充电") { return .powerbank }
        switch category {
        case .digital: return .phone
        case .wearable: return .watch
        case .audio: return .earbuds
        case .charging: return .powerbank
        default: return .box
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

    /// Flat hand-drawn icon kind, matched from the name first.
    var iconKind: ItemIconKind {
        ItemIconKind.forItem(name: name, category: category)
    }
}
