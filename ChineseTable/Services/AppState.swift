import Foundation
import Combine

enum AppMode: String { case user, admin }

struct PersistedState: Codable {
    var region: String = "NA_US"
    var plan: String = "B"
    var checked: [String] = []
    var allowSubPantry: Bool = false
    var moreStaples: Bool = false
    var cooked: [CookedRecord] = []
    var favs: [Int] = []
    var userComments: [CommentItem] = []
    var user: CurrentUser?
    var accounts: [String: UserAccount] = [:]
    var invites: [Invitation] = []
    var ledger: [LedgerEntry] = []
    var refunds: [RefundRequest] = []
    var socialSubs: [String] = []
    var otherView: Bool = false
    var refundThreshold: Int = 1000
    var metrics: Metrics = Metrics(planPick: ["A": 0, "B": 0, "C": 0], subClick: 0, channelClick: [:], pantryUse: 0, featureView: 0, done: 0)
    var menuOverrides: [String: Menu] = [:]
    var menuBanned: [String] = []
}

final class AppState: ObservableObject {
    private let storageKey = "chinese_table_ios_v1"

    @Published var persisted: PersistedState
    @Published var mode: AppMode = .user
    @Published var featureIdx: Int = 0
    @Published var currentStep: Int = 0
    @Published var toastText: String?

    private let rules: PointRules

    init() {
        let d = DataStore.shared.data
        rules = d.pointRules
        var def = PersistedState()
        def.checked = d.defaultChecked
        def.refundThreshold = rules.refund_threshold_default
        let demo = UserAccount(uid: "seed-inviter",
                               name: rules.invite_demo_name,
                               email: "demo-inviter@example.com",
                               provider: "演示账号",
                               region: "NA_US",
                               invite_code: rules.invite_code_demo,
                               invited_by: "",
                               registered_at: nil,
                               active_dates: [])
        def.accounts[demo.uid] = demo
        def.userComments = d.pendingSeed
        if let raw = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(PersistedState.self, from: raw) {
            persisted = saved
        } else {
            persisted = def
        }
    }

    func save() {
        if let raw = try? JSONEncoder().encode(persisted) {
            UserDefaults.standard.set(raw, forKey: storageKey)
        }
    }

    func toast(_ msg: String) {
        toastText = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            if self?.toastText == msg { self?.toastText = nil }
        }
    }

    // MARK: - 派生属性

    var region: String {
        get { persisted.region }
        set { persisted.region = newValue; save() }
    }

    var plan: String {
        get { persisted.plan }
        set {
            persisted.plan = newValue
            persisted.metrics.planPick[newValue, default: 0] += 1
            save()
        }
    }

    var features: [Feature] { DataStore.shared.data.features }

    var allMenus: [Menu] {
        let banned = Set(persisted.menuBanned)
        let base = DataStore.shared.data.menus.filter { !( $0.region_code != "DEFAULT" && banned.contains($0.id) ) }
        return base + persisted.menuOverrides.values.sorted { $0.id < $1.id }
    }

    func resolveMenu(date: String, region: String) -> Menu? {
        allMenus.first { $0.date == date && $0.region_code == region }
            ?? allMenus.first { $0.date == date && $0.region_code == "DEFAULT" }
    }

    func pointsOf(_ uid: String) -> Int {
        persisted.ledger.filter { $0.uid == uid }.reduce(0) { $0 + $1.delta }
    }

    func accountName(_ uid: String) -> String {
        if let acc = persisted.accounts[uid] { return acc.name }
        if uid == "seed-u1" { return "Sora T." }
        if uid == "seed-u2" { return "Ben K." }
        return uid.isEmpty ? "未知用户" : uid
    }

    func visibleComments(for dishId: Int, admin: Bool = false) -> [CommentItem] {
        let all = DataStore.shared.data.comments + persisted.userComments
        return all.filter { c in
            c.dish_id == dishId && (admin || c.status == "approved" || (persisted.otherView == false && c.uid == persisted.user?.uid))
        }
    }

    func pendingComments() -> [CommentItem] {
        persisted.userComments.filter { $0.status == "pending" }
    }

    // MARK: - 活跃窗口与邀请积分

    func recordActive() {
        guard let u = persisted.user else { return }
        let today = Logic.dateKey()
        guard var acc = persisted.accounts[u.uid] else { return }
        let reg = acc.registered_at ?? today
        acc.registered_at = reg
        if !acc.active_dates.contains(today) { acc.active_dates.append(today) }
        persisted.accounts[u.uid] = acc

        persisted.user?.registered_at = reg
        persisted.user?.active_window_end = Logic.shiftDay(reg, 6)
        persisted.user?.active_dates = acc.active_dates
        persisted.user?.active_streak = Logic.windowActiveDays(acc.active_dates, registeredAt: reg)
        persisted.user?.points = pointsOf(u.uid)

        if let idx = persisted.invites.firstIndex(where: { $0.invitee_uid == u.uid && $0.status != "invalid" }) {
            persisted.invites[idx].registered_at = reg
            persisted.invites[idx].window_end = Logic.shiftDay(reg, 6)
            if !persisted.invites[idx].active_dates.contains(today) {
                persisted.invites[idx].active_dates.append(today)
            }
            persisted.invites[idx].streak = Logic.windowActiveDays(persisted.invites[idx].active_dates, registeredAt: reg)
            checkInviteReward(&persisted.invites[idx])
        }
        save()
    }

    func addLedger(uid: String, delta: Int, source: String, refId: String, note: String) -> Bool {
        guard !uid.isEmpty else { return false }
        if delta > 0 && persisted.ledger.contains(where: { $0.uid == uid && $0.source == source && $0.ref_id == refId }) {
            return false
        }
        let now = Date()
        let hm = DateFormatter()
        hm.dateFormat = "HH:mm"
        let entry = LedgerEntry(id: "L\(Int(now.timeIntervalSince1970))\(Int.random(in: 100..<999))",
                                uid: uid, delta: delta, source: source, ref_id: refId,
                                note: note, d: "\(Logic.dateKey(now)) \(hm.string(from: now))")
        persisted.ledger.insert(entry, at: 0)
        return true
    }

    func checkInviteReward(_ inv: inout Invitation) {
        if inv.status == "rewarded" || inv.status == "invalid" { return }
        let need = rules.invite_active_days
        let reward = rules.invite_reward
        let hasPaid = persisted.ledger.contains { $0.source == "invite_7d_referred" && $0.ref_id == inv.id }
        if inv.streak < need || hasPaid { return }
        if !inv.window_end.isEmpty && Logic.dateKey() > inv.window_end { return }
        inv.status = "rewarded"
        inv.qualified_at = Logic.dateKey()
        inv.reward = reward
        _ = addLedger(uid: inv.invitee_uid, delta: reward, source: "invite_7d_referred", refId: inv.id,
                      note: "注册日起 7 个自然日内完成有效活跃，被邀请人奖励")
        _ = addLedger(uid: inv.inviter_uid, delta: reward, source: "invite_7d_inviter", refId: inv.id,
                      note: "被邀请人「\(accountName(inv.invitee_uid))」完成注册日起 7 日活跃，邀请人奖励")
        let rewardText = "注册日起 7 日活跃达标：被邀请人与邀请人各 +\(reward) 积分"
        toast(rewardText)
        save()
    }

    @discardableResult
    func completeSignup(email: String, name: String, inviteCode: String) -> Bool {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleanEmail.contains("@") else { toast("请填写有效邮箱"); return false }
        let today = Logic.dateKey()
        let uid = "u\(Int(Date().timeIntervalSince1970))"
        let used = Set(persisted.accounts.values.map { $0.invite_code })
        let code = Logic.genInviteCode(used: used)

        let inviterUID = persisted.accounts.first { $0.value.invite_code == inviteCode.uppercased() }?.key
        let user = CurrentUser(uid: uid,
                               name: name.isEmpty ? cleanEmail : name,
                               email: cleanEmail,
                               provider: "邮箱",
                               region: region,
                               invite_code: code,
                               invited_by: inviterUID ?? "",
                               registered_at: today,
                               active_window_end: Logic.shiftDay(today, 6),
                               active_dates: [today],
                               active_streak: 1,
                               points: 0)
        let acc = UserAccount(uid: uid, name: user.name, email: cleanEmail, provider: "邮箱",
                              region: region, invite_code: code, invited_by: inviterUID ?? "",
                              registered_at: today, active_dates: [today])
        persisted.user = user
        persisted.accounts[uid] = acc
        if let inviterUID = inviterUID {
            let inv = Invitation(id: "INV\(Int(Date().timeIntervalSince1970))",
                                 invite_code: inviteCode.uppercased(),
                                 inviter_uid: inviterUID,
                                 invitee_uid: uid,
                                 bound_at: today,
                                 registered_at: today,
                                 window_end: Logic.shiftDay(today, 6),
                                 active_dates: [today],
                                 streak: 1,
                                 status: "active",
                                 qualified_at: "",
                                 reward: 0,
                                 active_rule: "registration_7d")
            persisted.invites.append(inv)
            toast("邀请关系已绑定：\(accountName(inviterUID)) · 注册日起 7 个自然日活跃后双方各 +\(rules.invite_reward) 分")
        } else {
            toast("注册成功，个人邀请码 \(code)")
        }
        save()
        recordActive()
        return true
    }

    func logout() {
        persisted.user = nil
        save()
        toast("已退出登录")
    }

    // MARK: - UGC、打卡与退款

    @discardableResult
    func submitComment(dishId: Int, tag: String, plan: String, text: String, photos: [String]) -> Bool {
        guard persisted.user != nil else { toast("请先注册或登录"); return false }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || !photos.isEmpty else { toast("写点内容或附一张照片"); return false }
        var c = CommentItem(cid: "c\(Int(Date().timeIntervalSince1970))",
                            uid: persisted.user!.uid,
                            dish_id: dishId,
                            u: persisted.user!.name,
                            tag: tag,
                            plan: plan,
                            txt: trimmed.isEmpty ? "（附做菜照片）" : trimmed,
                            photos: photos,
                            status: "pending",
                            reviewNote: "",
                            help: 0,
                            d: "刚刚")
        if photos.isEmpty { c.photos = [] }
        persisted.userComments.insert(c, at: 0)
        toast("已提交，待审核 · 仅自己可见")
        save()
        return true
    }

    func reviewComment(cid: String, approve: Bool, note: String = "") {
        guard let idx = persisted.userComments.firstIndex(where: { $0.cid == cid }) else { return }
        persisted.userComments[idx].status = approve ? "approved" : "rejected"
        persisted.userComments[idx].reviewNote = approve ? "" : (note.isEmpty ? "内容不符合社区规范" : note)
        save()
        toast(approve ? "已通过并公开" : "已驳回，作者可见理由")
    }

    func toggleCooked(dishId: Int, stars: Int) {
        guard persisted.user != nil else { toast("请先注册或登录"); return }
        let today = Logic.dateKey()
        if let idx = persisted.cooked.firstIndex(where: { $0.date == today && $0.dish_id == dishId }) {
            persisted.cooked.remove(at: idx)
            toast("已取消打卡")
        } else {
            persisted.cooked.insert(CookedRecord(date: today, dish_id: dishId, plan: plan, stars: stars), at: 0)
            persisted.metrics.done += 1
            toast("打卡成功 · 方案 \(plan) · \(stars) 星")
        }
        save()
        recordActive()
    }

    func toggleFav(_ dishId: Int) {
        guard persisted.user != nil else { toast("请先注册或登录"); return }
        if persisted.favs.contains(dishId) {
            persisted.favs.removeAll { $0 == dishId }
            toast("已取消收藏")
        } else {
            persisted.favs.append(dishId)
            toast("已收藏")
        }
        save()
    }

    func submitRefund(receipt: String) {
        guard let u = persisted.user else { toast("请先注册或登录"); return }
        let threshold = persisted.refundThreshold
        guard pointsOf(u.uid) >= threshold else { toast("余额不足 \(threshold) 分"); return }
        guard persisted.refunds.first(where: { $0.uid == u.uid }) == nil else { toast("每账号仅可申请一次"); return }
        guard !receipt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { toast("请填写购买凭证订单号"); return }
        let rid = "RF\(Int(Date().timeIntervalSince1970))"
        persisted.refunds.append(RefundRequest(id: rid, uid: u.uid, user: u.name, receipt: receipt,
                                               points: threshold, status: "pending", d: Logic.dateKey()))
        _ = addLedger(uid: u.uid, delta: -threshold, source: "refund_freeze", refId: rid, note: "冻结 \(threshold) 分申请退还购机款")
        toast("已提交，冻结 \(threshold) 分")
        save()
    }

    func setRefundThreshold(_ value: Int) {
        persisted.refundThreshold = max(100, value)
        save()
        toast("退款门槛已改为 \(persisted.refundThreshold) 分（仅影响新申请）")
    }

    /// 原型演示：把注册日起 7 个自然日窗口内的活跃补齐，用于验证邀请奖励
    func simulate7DayWindow() {
        guard let u = persisted.user else { toast("请先注册或登录"); return }
        let reg = u.registered_at
        var dates = persisted.accounts[u.uid]?.active_dates ?? []
        for i in 0..<7 {
            let d = Logic.shiftDay(reg, i)
            if !dates.contains(d) { dates.append(d) }
        }
        persisted.accounts[u.uid]?.active_dates = dates
        persisted.user?.active_dates = dates
        persisted.user?.active_streak = Logic.windowActiveDays(dates, registeredAt: reg)
        if let idx = persisted.invites.firstIndex(where: { $0.invitee_uid == u.uid && $0.status != "invalid" }) {
            persisted.invites[idx].active_dates = dates
            persisted.invites[idx].streak = Logic.windowActiveDays(dates, registeredAt: reg)
            checkInviteReward(&persisted.invites[idx])
        }
        save()
        toast("已补齐注册日起 7 日活跃（原型演示）")
    }
}
