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

/// Which icon to show for an item.
/// Auto-icon engine: runs automatically whenever an item is added,
/// edited or imported — no network, no AI, fully offline.
/// Resolution order (most specific first):
///   1. keyword match on the item NAME (Chinese + English, case-insensitive)
///   2. category fallback (e.g. 数码 -> phone)
///   3. first-character tile (.initial) — so no item ever shows a
///      blank or broken icon again.
enum ItemIconKind {
    case phone, tablet, laptop, desktop, watch, band, earbuds, headphones,
         powerbank, camera, speaker, keyboard, mouse, monitor, router, tv,
         appliance, bike, shoes, clothing, bag, glasses, console, controller,
         drone, car, book, furniture, instrument, printer, box, initial(String)

    /// Ordered (keyword, kind) rules. Order matters: specific product
    /// words come before brand words (e.g. 耳机 before 索尼, macbook
    /// before 苹果), so "索尼耳机" -> earbuds and "苹果笔记本" -> laptop.
    private static let rules: [(keywords: [String], kind: ItemIconKind)] = [
        (["airpods", "耳机", "耳塞", "buds", "蓝牙耳机", "头戴式", "头戴"], .earbuds),
        (["ipad", "平板", "tablet", "matepad", "小米平板"], .tablet),
        (["macbook", "笔记本", "游戏本", "将星", "拯救者", "legion", "thinkpad", "暗影精灵", "机械革命", "雷神", "外星人", "alienware", "surface", "laptop", "x17", "x16", "y7000", "电脑", "台式机"], .laptop),
        (["台式", "一体机", "imac", "mini主机", "主机"], .desktop),
        (["手表", "watch", "apple watch", "小米手表", "华为手表"], .watch),
        (["手环", "band", "小米手环"], .band),
        (["iphone", "手机", "promax", "pro max", "小米", "xiaomi", "红米", "redmi", "华为", "huawei", "荣耀", "honor", "一加", "oneplus", "oppo", "vivo", "realme", "真我", "三星", "samsung", "pixel", "魅族", "meizu", "苹果16", "苹果15", "苹果14", "苹果13"], .phone),
        (["相机", "尼康", "nikon", "佳能", "canon", "富士", "fujifilm", "fuji", "徕卡", "leica", "宾得", "pentax", "奥林巴斯", "olympus", "松下", "lumix", "索尼相机", "sony相机", "大疆", "dji", "gopro", "insta", "ace", "运动相机", "微单", "单反", "镜头", "z30", "z50", "z6", "z7", "z8", "a7", "a6400", "a6700", "osmo"], .camera),
        (["充电宝", "充电器", "酷态科", "cuktech", "power bank", "powerbank", "充电", "插线板", "充电线", "数据线"], .powerbank),
        (["音箱", "音响", "speaker", "homepod", "小爱", "天猫精灵", "小度"], .speaker),
        (["键盘", "keyboard"], .keyboard),
        (["鼠标", "mouse"], .mouse),
        (["显示器", "monitor", "显示屏"], .monitor),
        (["路由器", "router", "wifi", "wi-fi", "网关", "交换机"], .router),
        (["电视", "tv", "投影仪", "投影"], .tv),
        (["冰箱", "洗衣机", "空调", "电饭煲", "吹风机", "吸尘器", "扫地机", "机器人", "电风扇", "加湿器", "空气净化器", "热水器", "微波炉", "烤箱"], .appliance),
        (["自行车", "电动车", "电瓶车", "滑板车", "摩托车", "bike", "单车"], .bike),
        (["鞋", "运动鞋", "跑鞋", "靴子", "shoes", "sneaker"], .shoes),
        (["衣服", "外套", "羽绒", "夹克", "卫衣", "衬衫", "裤子", "牛仔裤", "t恤", "毛衣", "裙子", "大衣"], .clothing),
        (["背包", "书包", "钱包", "手提包", "行李箱", "包包"], .bag),
        (["眼镜", "墨镜", "太阳镜"], .glasses),
        (["游戏机", "ps5", "ps4", "switch", "xbox", "任天堂", "游戏", "console"], .console),
        (["手柄", "控制器", "controller", "摇杆"], .controller),
        (["无人机", "drone", "航拍"], .drone),
        (["汽车", "轿车", "车"], .car),
        (["书", "课本", "小说", "漫画"], .book),
        (["桌子", "椅子", "床", "沙发", "台灯", "灯"], .furniture),
        (["吉他", "钢琴", "乐器", "尤克里里"], .instrument),
        (["打印机", "printer"], .printer),
        // Brand words that imply a camera, checked after the specific
        // product words above so "索尼耳机" still lands on earbuds.
        (["索尼", "sony"], .camera),
        (["苹果", "apple"], .phone),
        (["华为", "小米", "大疆"], .phone),
    ]

    static func forItem(name: String, category: ItemCategory) -> ItemIconKind {
        let n = name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        for rule in rules {
            if rule.keywords.contains(where: { n.contains($0) }) {
                return rule.kind
            }
        }
        switch category {
        case .digital: return .phone
        case .wearable: return .watch
        case .audio: return .earbuds
        case .charging: return .powerbank
        case .sports: return .bike
        case .home: return .appliance
        case .clothing: return .clothing
        case .other: return .initial(String(n.prefix(1)))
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
