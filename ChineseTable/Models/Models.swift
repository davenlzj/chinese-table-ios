import Foundation

// MARK: - Flexible scalar (JSON 里部分字段可能是字符串或对象)

struct FlexibleString: Codable {
    var value: String

    init(_ value: String = "") { self.value = value }

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self.value = ""; return }
        if let s = try? c.decode(String.self) { self.value = s; return }
        if let obj = try? c.decode([String: FlexibleString].self) {
            self.value = obj["link"]?.value ?? obj["v"]?.value ?? obj["f"]?.value ?? obj.values.first?.value ?? ""
            return
        }
        self.value = ""
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(value)
    }
}

// MARK: - 主数据

struct Step: Codable, Identifiable {
    var id: String { "\(t)|\(m)|\(sec)" }
    let t: String
    let m: String
    let sec: String
    let vt: String
    let vd: String
    let timer: Int
}

struct Video: Codable {
    let bvid: String
    let title: String
    let author: String
    let duration: String
    let play: Double
    let embed: String
    let source: String
    let license: String
}

struct AudioAsset: Codable {
    let audio: String
    let vtt: String
    let sec: Int
    let kind: String
    let en: String?
    let script: String?
    let voice: String
}

struct Dish: Codable, Identifiable {
    let id: Int
    let cuisine: String
    let name: String
    let en: String
    let enReady: Bool
    let main: [String]
    let sides: [String]
    let season: [String]
    let mainAvail: String
    let under60: Bool
    let mins: Int
    let first45: Bool
    let strict11: Bool
    let relaxed28: Bool
    let gap: String
    let subTip: String
    let excludeReason: String
    let planNote: String
    let buyLevel: String
    let allergens: String
    let contentVersion: Int
    let img: String
    let steps: [Step]
    let videoReady: Bool
    let video: Video?
    let audio: AudioAsset?
    let audio_cn: AudioAsset?
}

struct Seasoning: Codable, Identifiable {
    var id: String { name }
    let name: String
    let count: Int
    let avail: String
    let offline: String
    let online: String
    let sub: String
    let note: String
}

struct Region: Codable, Identifiable {
    var id: String { code }
    let code: String
    let name: String
    let score: Int
    let prio: String
    let demand: Int
    let channel: Int
    let pay: Int
    let fulfill: Int
    let channels: [String]
    let strategy: String
}

struct Feature: Codable, Identifiable {
    var id: String { date }
    let date: String
    let dish_id: Int
    let title: String
    let lead: String
    let reason: String
    let dish_version: Int
    let status: String
    let editor: String
}

struct MenuItem: Codable, Identifiable {
    var id: String { slot + "-" + (dish_id.map { String($0) } ?? custom) }
    let slot: String
    let dish_id: Int?
    let custom: String
    let en: String
    let mins: Int
    let badge: String
}

struct Menu: Codable, Identifiable {
    var id: String { date + "|" + region_code }
    let date: String
    let region_code: String
    let title: String
    let note: String
    let items: [MenuItem]
    let status: String
}

struct Supplier: Codable, Identifiable {
    var id: String { name }
    let name: String
    let loc: String
    let years: Double
    let rating: Double
    let reviews: Double
    let ontime: Double
    let revenue: Double
    let reorder: Double
    let cert: String
    let score: Double
}

struct Product: Codable, Identifiable {
    var id: String { name }
    let cat: String
    let name: String
    let supplier: String
    let rating: Double
    let reviews: Double
    let sold: Double
    let reorder: Double
    let price: String
    let moq: String
    let cert: String
    let note: FlexibleString
    let url: FlexibleString
}

struct CommentItem: Codable, Identifiable {
    var id: String { cid }
    let cid: String
    let uid: String
    let dish_id: Int
    let u: String
    let tag: String
    let plan: String
    let txt: String
    var photos: [String]
    var status: String
    var reviewNote: String
    let help: Int
    let d: String
}

struct PointRules: Codable {
    let invite_active_days: Int
    let invite_reward: Int
    let refund_threshold: Int
    let refund_threshold_editable: Bool
    let refund_threshold_default: Int
    let social_video_min_play: Int
    let social_video_points: Int
    let active_rule: String
    let invite_code_demo: String
    let invite_demo_name: String
    let content_form: String
}

struct AppData: Codable {
    let dishes: [Dish]
    let seasonings: [Seasoning]
    let regions: [Region]
    let features: [Feature]
    let menus: [Menu]
    let suppliers: [Supplier]
    let products: [Product]
    let staples: [String]
    let defaultChecked: [String]
    let comments: [CommentItem]
    let pendingSeed: [CommentItem]
    let pointRules: PointRules
    let ugcGuidelines: [String]
}

// MARK: - 用户态与业务记录

struct UserAccount: Codable, Identifiable {
    var id: String { uid }
    let uid: String
    var name: String
    let email: String
    let provider: String
    let region: String
    let invite_code: String
    let invited_by: String
    var registered_at: String?
    var active_dates: [String]
}

struct CurrentUser: Codable, Identifiable {
    var id: String { uid }
    let uid: String
    let name: String
    let email: String
    let provider: String
    var region: String
    let invite_code: String
    let invited_by: String
    var registered_at: String
    var active_window_end: String
    var active_dates: [String]
    var active_streak: Int
    var points: Int
}

struct Invitation: Codable, Identifiable {
    let id: String
    let invite_code: String
    let inviter_uid: String
    let invitee_uid: String
    let bound_at: String
    var registered_at: String?
    var window_end: String
    var active_dates: [String]
    var streak: Int
    var status: String
    var qualified_at: String
    var reward: Int
    let active_rule: String
}

struct LedgerEntry: Codable, Identifiable {
    let id: String
    let uid: String
    let delta: Int
    let source: String
    let ref_id: String
    let note: String
    let d: String
}

struct RefundRequest: Codable, Identifiable {
    let id: String
    let uid: String
    let user: String
    let receipt: String
    let points: Int
    let status: String
    let d: String
}

struct CookedRecord: Codable, Identifiable {
    var id: String { "\(date)-\(dish_id)" }
    let date: String
    let dish_id: Int
    let plan: String
    let stars: Int
}

struct Metrics: Codable {
    var planPick: [String: Int]
    var subClick: Int
    var channelClick: [String: Int]
    var pantryUse: Int
    var featureView: Int
    var done: Int
}
