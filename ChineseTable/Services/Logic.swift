import Foundation

struct Ingredient {
    let name: String
    let kind: String
    let tag: String
}

struct PlanRow {
    let name: String
    let detail: String
    let note: String
}

struct PlanResult {
    let title: String
    let summary: [(String, String)]
    let rows: [PlanRow]
    let channels: [(String, String)]
    let items: [Ingredient]
}

enum Logic {
    static let aliases: [String: String] = [
        "淀粉少许": "淀粉", "淀粉勾芡": "淀粉", "淀粉": "玉米淀粉", "料酒少许": "料酒", "酱油少许": "酱油",
        "红油": "红油／辣椒油", "辣椒油": "红油／辣椒油", "绍兴黄酒": "料酒", "黄酒": "料酒",
        "高汤": "高汤／骨汤", "猪骨汤": "高汤／骨汤", "老鸭汤": "高汤／骨汤", "老母鸡汤": "高汤／骨汤", "羊骨高汤": "高汤／骨汤",
        "清水": "清水", "冰水": "清水", "热油": "食用油", "鸡蛋清": "蛋清", "蛋液": "蛋液",
        "酵母或泡打粉": "酵母／泡打粉", "韩式辣椒酱或辣椒粉": "韩式辣椒酱／辣椒粉", "东北大酱": "大酱",
        "姜醋": "姜醋汁", "姜醋汁（香醋白糖姜末）": "姜醋汁", "糖醋汁（糖醋生抽番茄酱）": "糖醋汁",
        "卤水香料（八角桂皮香叶草果甘草南姜）": "卤水香料", "清汤（老鸡火腿吊制）": "清汤", "奶汤（猪骨鸡架熬制）": "奶汤",
        "花椒盐（花椒盐）": "花椒盐", "葱姜": "葱姜蒜（鲜）", "葱姜蒜": "葱姜蒜（鲜）", "姜葱": "葱姜蒜（鲜）",
        "蒜末": "葱姜蒜（鲜）", "姜末": "葱姜蒜（鲜）", "姜丝": "葱姜蒜（鲜）", "姜片": "葱姜蒜（鲜）",
        "蒜蓉": "葱姜蒜（鲜）", "葱花": "葱姜蒜（鲜）", "香葱": "葱姜蒜（鲜）", "蒜泥": "葱姜蒜（鲜）", "蒜苗": "葱姜蒜（鲜）",
        "白胡椒": "白胡椒", "胡椒粉": "白胡椒", "胡椒": "白胡椒", "干辣椒段": "干辣椒", "葱段": "葱姜蒜（鲜）"
    ]

    static let availToTag: [String: String] = [
        "易得": "Local", "国际区／亚超常见": "Intl", "需中式亚超": "Asian", "特殊难找": "Hard"
    ]

    static let commonStaples: Set<String> = ["盐", "白糖", "冰糖", "红糖", "食用油", "清水", "高汤／骨汤", "花生油", "猪油"]

    static let hardWords = ["鱼翅", "燕窝", "石蛙", "海肠", "灰水", "臭卤", "樟树叶", "黄泥", "瓦罐", "肉燕皮", "黄元米", "肠衣", "木屑"]
    static let intlWords = ["蚝油", "河粉", "米粉", "腊肉", "酸菜", "梅菜", "咸菜", "榨菜", "皮蛋", "火腿", "鱿鱼", "牡蛎", "豆腐皮", "面筋", "鸭血", "猪血", "腰花", "大肠", "糯米粉", "澄面", "碱水面", "粽叶", "荷叶", "米酒", "鱼露", "糯米", "面粉", "面条", "面饼", "饺子皮", "馄饨皮", "云吞皮"]
    static let asianWords = ["郫县豆瓣", "豆瓣酱", "豆豉", "甜面酱", "老抽", "香醋", "花椒", "红油", "剁椒", "泡椒", "腐乳", "韭菜花", "大酱", "沙姜", "沙茶酱", "黑麻油", "糟卤", "香糟", "虾油", "叉烧酱", "酸梅酱", "蒸鱼豉油", "腊味", "香肠", "红曲米", "卤水香料", "干黄酱", "黄豆酱", "桂花"]
    static let localWords = ["鸡", "鸭", "猪", "牛", "羊", "鱼", "虾", "蟹", "蛋", "豆腐", "土豆", "红薯", "茄子", "青椒", "红椒", "白菜", "西兰花", "花菜", "萝卜", "黄瓜", "冬瓜", "番茄", "西红柿", "米饭", "菠萝", "青豆", "豌豆", "玉米", "香菇", "蘑菇", "木耳", "韭菜", "菠菜", "芹菜", "生菜", "洋葱", "胡萝卜", "莲藕", "笋", "豆芽", "莴笋", "芋头", "南瓜", "山药", "培根", "面包糠", "花生", "芝麻", "白糖", "红糖", "冰糖", "盐", "食用油", "花生油", "猪油", "牛油", "白醋", "米醋", "生抽", "酱油", "番茄酱", "香油", "芝麻酱", "料酒", "淀粉", "八角", "桂皮", "香叶", "丁香", "蜂蜜", "牛奶", "黄油", "酵母", "茶叶", "孜然", "五香粉", "香菜", "紫苏", "啤酒", "芥末", "辣酱油", "梨汁", "清水"]

    static let fallbackSubs: [(String, String)] = [
        ("老抽", "生抽 + 糖色或糖蜜 2 g，上色偏浅"),
        ("香醋", "白醋 12 ml + 白糖 3 g，酸香层次变单一"),
        ("米醋", "白醋等量，用量略减"),
        ("花椒", "黑胡椒碎 1 g + 少许橙皮屑，无麻感"),
        ("豆瓣", "韩式辣酱＋白味噌 2:1，或豆酱＋辣椒油 1:1"),
        ("豆豉", "黑豆蒜酱（Black Bean Garlic Sauce）或省去"),
        ("剁椒", "Sambal Oelek 或韩式辣酱＋米醋"),
        ("泡椒", "Sambal Oelek＋米醋"),
        ("蒸鱼豉油", "生抽＋少许白糖"),
        ("甜面酱", "海鲜酱＋白味噌 3:1"),
        ("蚝油", "生抽＋少许糖，鲜味略淡"),
        ("料酒", "干雪利酒 1:1"),
        ("腊肉", "培根或烟熏猪肉"),
        ("酸菜", "德国酸菜（Sauerkraut）冲净后使用"),
        ("蒸鱼", "生抽加少许糖"),
        ("红油", "辣椒粉＋五香粉，热油现泼（5 分钟）")
    ]

    static func norm(_ name: String) -> String {
        let s = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return aliases[s] ?? s
    }

    static func stapleKey(_ name: String) -> String {
        let k = norm(name)
        if DataStore.shared.seasoning(k) != nil { return k }
        if k.range(of: "葱|姜|蒜", options: .regularExpression) != nil { return "姜葱蒜（鲜）" }
        if k.contains("淀粉") { return "玉米淀粉" }
        if k.contains("胡椒") { return "白胡椒" }
        return k
    }

    static func classify(_ name: String) -> String {
        let n = norm(name)
        if let s = DataStore.shared.seasoning(n), let tag = availToTag[s.avail] { return tag }
        if hardWords.contains(where: { n.contains($0) }) { return "Hard" }
        if asianWords.contains(where: { n.contains($0) }) { return "Asian" }
        if intlWords.contains(where: { n.contains($0) }) { return "Intl" }
        if localWords.contains(where: { n.contains($0) }) { return "Local" }
        return "Intl"
    }

    static func subFor(_ name: String) -> String {
        let k = norm(name)
        if let s = DataStore.shared.seasoning(k), !s.sub.isEmpty { return s.sub }
        for (a, b) in fallbackSubs where k.contains(a) { return b }
        return ""
    }

    static func ingList(_ d: Dish) -> [Ingredient] {
        var out: [Ingredient] = []
        out += d.main.map { Ingredient(name: $0, kind: "主料", tag: classify($0)) }
        out += d.sides.map { Ingredient(name: $0, kind: "配菜", tag: classify($0)) }
        out += d.season.map { Ingredient(name: $0, kind: "辅料（调味）", tag: classify($0)) }
        return out
    }

    static func reuseCount(_ name: String) -> Int {
        let k = norm(name)
        if let s = DataStore.shared.seasoning(k) { return s.count }
        return DataStore.shared.data.dishes.filter { d in
            (d.main + d.sides + d.season).contains { stapleKey($0) == k }
        }.count
    }

    static func qtyOf(_ name: String, idx: Int) -> String {
        let ml = [15, 10, 20, 5, 30]
        let g = [15, 30, 10, 20, 50, 8, 5, 40, 25, 12]
        if name.range(of: "油|酒|醋|汁|水|奶", options: .regularExpression) != nil {
            return "\(ml[idx % ml.count]) ml"
        }
        return "\(g[idx % g.count]) g"
    }

    static func buildPlan(_ d: Dish, plan: String, region: String) -> PlanResult {
        let items = ingList(d).filter { $0.tag == "Asian" || $0.tag == "Hard" }
        var rows: [PlanRow] = []
        var summary: [(String, String)] = []
        var channels: [(String, String)] = []
        let title: String

        if plan == "A" {
            for x in items {
                let sub = subFor(x.name)
                rows.append(PlanRow(name: x.name,
                                    detail: sub.isEmpty ? "无合适替代，建议选 B / C 档或换一道菜" : sub,
                                    note: sub.isEmpty ? "不硬凑" : "风味有折损"))
            }
            summary = [("亚超次数", "0 次"), ("需替换", "\(items.count) 味"), ("口径", "只用普通超市货架")]
            channels = [("Walmart / Tesco / Carrefour / Coles", "普通货架"), ("本地生鲜配送", "Instacart 等")]
            title = "全部在欧美普通超市货架买齐，不跑亚超"
        } else if plan == "B" {
            for x in items {
                let n = reuseCount(x.name)
                let place = DataStore.shared.seasoning(norm(x.name))?.offline ?? "华人超市 / 亚洲食品区"
                rows.append(PlanRow(name: x.name, detail: place, note: "一次买齐可覆盖约 \(n) 道菜"))
            }
            summary = [("亚超次数", "1 次"), ("需补", "\(items.count) 味"), ("定位", "默认推荐，底料复用率最高")]
            channels = [("99 Ranch / H Mart / 大华 T&T", "线下亚超"), ("Weee! / Yamibuy", "美国线上"), ("Joybuy / UKCNSHOP", "英国线上"), ("Waysia", "欧洲线上")]
            title = "补 \(items.count) 味核心料，一次买齐摊薄一周买料成本"
        } else {
            for x in items {
                rows.append(PlanRow(name: x.name,
                                    detail: x.tag == "Hard" ? "主流平台多无现货，需专门食材店或自制" : "按当前地区跳转线上中超",
                                    note: "500 ml 小包装即可，优先凑免运门槛"))
            }
            summary = [("亚超次数", "0 次"), ("线上缺口", "\(items.count) 味"), ("成交方式", "站外平台，App 不接支付")]
            channels = DataStore.shared.channelsFor(region).map { ($0, "按地区给出的站外入口") }
            title = "主料配菜本地买，只把 \(items.count) 味缺口线上补齐（站外成交）"
        }
        return PlanResult(title: title, summary: summary, rows: rows, channels: channels, items: items)
    }

    // MARK: - 日期与 7 日窗口

    static func dateKey(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    static func shiftDay(_ key: String, _ delta: Int) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        f.dateFormat = "yyyy-MM-dd"
        guard let base = f.date(from: key) else { return key }
        let next = Calendar(identifier: .gregorian).date(byAdding: .day, value: delta, to: base) ?? base
        return f.string(from: next)
    }

    static func windowActiveDays(_ dates: [String], registeredAt: String) -> Int {
        let set = Set(dates)
        var n = 0
        for i in 0..<7 {
            if set.contains(shiftDay(registeredAt, i)) { n += 1 }
        }
        return n
    }

    static func genInviteCode(used: Set<String>) -> String {
        let alphabet = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        var code = ""
        repeat {
            code = (0..<8).map { _ in String(alphabet.randomElement()!) }.joined()
        } while used.contains(code)
        return code
    }
}
