import SwiftUI

// MARK: - 菜品卡片

struct DishCard: View {
    let dish: Dish
    var badge: String = ""
    var onOpen: (Int) -> Void

    var body: some View {
        Button { onOpen(dish.id) } label: {
            VStack(alignment: .leading, spacing: 6) {
                ZStack(alignment: .topLeading) {
                    BundleImage(path: dish.img, height: 110)
                    if !badge.isEmpty {
                        Text(badge).font(.caption2.weight(.semibold)).foregroundColor(.white)
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(Color.black.opacity(0.68)).cornerRadius(6)
                            .padding(6)
                    }
                }
                Text("#\(dish.id) · \(dish.cuisine)").font(.caption2).foregroundColor(.secondary)
                Text(dish.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                Text(dish.en).font(.caption2).foregroundColor(.secondary).lineLimit(1)
                HStack(spacing: 4) {
                    TagPill(text: "\(dish.mins) 分钟", kind: "neutral")
                    if dish.strict11 { TagPill(text: "严筛 11", kind: "Local") }
                    else if dish.relaxed28 { TagPill(text: "放宽 28", kind: "Sub") }
                    TagPill(text: dish.buyLevel == "Local" ? "全料易得" : (dish.buyLevel == "Hard" ? "特殊难找" : "需亚超/国际区"),
                            kind: dish.buyLevel == "Local" ? "Local" : (dish.buyLevel == "Hard" ? "red" : "Asian"))
                }
            }
            .padding(8)
            .background(Color(.secondarySystemBackground))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 日期条

struct DateStrip: View {
    let dates: [String]
    @Binding var index: Int

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(dates.enumerated()), id: \.offset) { i, d in
                    Button {
                        index = i
                    } label: {
                        VStack(spacing: 2) {
                            Text(String(d.dropFirst(5))).font(.caption.weight(.semibold))
                            Text(i == 0 ? "今日" : "Day \(i + 1)").font(.caption2)
                        }
                        .frame(width: 64, height: 48)
                        .background(index == i ? Color.red : Color(.tertiarySystemBackground))
                        .foregroundColor(index == i ? .white : .primary)
                        .cornerRadius(10)
                    }
                }
            }
        }
    }
}

// MARK: - 每日一菜

struct FeatureView: View {
    @EnvironmentObject var state: AppState
    @State private var showSignup = false
    @State private var showDish: Int? = nil
    @State private var stars = 5

    var body: some View {
        let features = state.features
        let idx = min(state.featureIdx, max(0, features.count - 1))
        let f = features[idx]
        let d = DataStore.shared.dish(f.dish_id)

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                DateStrip(dates: features.map { $0.date }, index: Binding(
                    get: { state.featureIdx },
                    set: { state.featureIdx = $0; state.currentStep = 0; state.save() }
                ))
                if let d = d {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("每日一菜 · 独立推文 · \(f.date)")
                            .font(.caption.weight(.semibold)).foregroundColor(.white)
                        Text(f.title).font(.title2.weight(.bold)).foregroundColor(.white)
                        Text("\(d.name) · \(d.cuisine) · \(d.en) · \(d.mins) 分钟")
                            .font(.subheadline).foregroundColor(.white.opacity(0.9))
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [.red, .orange], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .cornerRadius(14)

                    HStack(spacing: 8) {
                        Button(state.persisted.favs.contains(d.id) ? "★ 已收藏" : "☆ 收藏这道菜") {
                            state.toggleFav(d.id)
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Color(.tertiarySystemBackground)).cornerRadius(8)

                        Button("我做完了 · 打卡") {
                            state.toggleCooked(dishId: d.id, stars: stars)
                        }
                        .font(.caption.weight(.semibold)).foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Color.red).cornerRadius(8)

                        Picker("星级", selection: $stars) {
                            ForEach(1...5, id: \.self) { Text("\($0)★").tag($0) }
                        }
                        .pickerStyle(.menu)

                        Spacer()
                        Button("看菜谱主数据 →") { showDish = d.id }
                            .font(.caption.weight(.semibold))
                    }

                    SectionCard(title: "这道菜的特色", subtitle: "每日一菜 = 独立推文，非菜谱复制") {
                        Text(f.lead).font(.subheadline)
                        Text(f.reason).font(.caption).foregroundColor(.secondary)
                    }
                    DishContent(dish: d)
                }
            }
            .padding()
        }
        .navigationTitle("每日一菜")
        .onAppear {
            state.persisted.metrics.featureView += 1
            state.save()
            state.recordActive()
        }
        .sheet(isPresented: $showSignup) { SignupView().environmentObject(state) }
        .sheet(isPresented: Binding(get: { showDish != nil }, set: { if !$0 { showDish = nil } })) {
            if let id = showDish { DishDetailView(dishId: id).environmentObject(state) }
        }
    }
}

// MARK: - 每日菜单

struct MenuView: View {
    @EnvironmentObject var state: AppState
    @State private var day: Int = 0
    @State private var showDish: Int? = nil

    var body: some View {
        let dates = Array(Set(state.allMenus.map { $0.date })).sorted()
        let idx = min(day, max(0, dates.count - 1))
        let date = dates[idx]
        let menu = state.resolveMenu(date: date, region: state.region)

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("地区", selection: Binding(get: { state.region }, set: { state.region = $0; state.save() })) {
                    ForEach(DataStore.shared.data.regions) { r in
                        Text("\(r.code) · \(r.name)").tag(r.code)
                    }
                }
                .pickerStyle(.menu)

                DateStrip(dates: dates, index: $day)

                if let menu = menu {
                    SectionCard(title: menu.title, subtitle: "region=\(menu.region_code) · \(menu.status)") {
                        Text(menu.note).font(.caption).foregroundColor(.secondary)
                        ForEach(menu.items) { item in
                            HStack(spacing: 10) {
                                TagPill(text: item.slot, kind: "Sub")
                                VStack(alignment: .leading, spacing: 2) {
                                    if let did = item.dish_id, let d = DataStore.shared.dish(did) {
                                        Button("\(d.name)  \(d.en)") { showDish = did }
                                            .font(.subheadline.weight(.semibold))
                                    } else {
                                        Text(item.custom).font(.subheadline.weight(.semibold))
                                        Text(item.en).font(.caption).foregroundColor(.secondary)
                                    }
                                    HStack {
                                        TagPill(text: "\(item.mins) 分钟", kind: "neutral")
                                        TagPill(text: item.badge, kind: "Local")
                                    }
                                }
                                Spacer()
                            }
                            .padding(.vertical, 6)
                            Divider().opacity(0.35)
                        }
                    }
                }
                SectionCard(title: "当前地区买料渠道") {
                    Text("\(state.region) · \(DataStore.shared.regionName(state.region))")
                        .font(.subheadline.weight(.semibold))
                    ForEach(DataStore.shared.channelsFor(state.region), id: \.self) { c in
                        Text("· \(c)").font(.caption).foregroundColor(.secondary)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("每日菜单")
        .onAppear { state.recordActive() }
        .sheet(isPresented: Binding(get: { showDish != nil }, set: { if !$0 { showDish = nil } })) {
            if let id = showDish { DishDetailView(dishId: id).environmentObject(state) }
        }
    }
}

// MARK: - 配料反推

struct PantryView: View {
    @EnvironmentObject var state: AppState
    @State private var showDish: Int? = nil

    var body: some View {
        let staples = DataStore.shared.data.staples
        let list = state.persisted.moreStaples ? staples : Array(staples.prefix(10))
        let picked = Set(state.persisted.checked.map { Logic.stapleKey($0) })
        let matches = computeMatches(picked: picked, allowSub: state.persisted.allowSubPantry)

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SectionCard(title: "家里已有的底料", subtitle: "已勾 \(state.persisted.checked.count) / \(staples.count) 味") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 108))], spacing: 8) {
                        ForEach(list, id: \.self) { s in
                            let on = state.persisted.checked.contains(s)
                            Button {
                                if on { state.persisted.checked.removeAll { $0 == s } }
                                else { state.persisted.checked.append(s) }
                                state.persisted.metrics.pantryUse += 1
                                state.save()
                            } label: {
                                Text(s).font(.caption.weight(.medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(on ? Color.red.opacity(0.16) : Color(.tertiarySystemBackground))
                                    .foregroundColor(on ? .red : .primary)
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(on ? Color.red : Color.clear, lineWidth: 1))
                                    .cornerRadius(8)
                            }
                        }
                    }
                    Toggle("允许普通超市近似替代", isOn: Binding(
                        get: { state.persisted.allowSubPantry },
                        set: { state.persisted.allowSubPantry = $0; state.save() }
                    ))
                    .font(.caption)
                    Button(state.persisted.moreStaples ? "收起常用调料" : "展开更多调料（共 \(staples.count) 味）") {
                        state.persisted.moreStaples.toggle(); state.save()
                    }
                    .font(.caption).foregroundColor(.blue)
                }

                Text("命中 \(matches.count) 道菜" + (matches.count > 60 ? "（显示前 60 道）" : ""))
                    .font(.headline)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(matches.prefix(60), id: \.dish.id) { m in
                        DishCard(dish: m.dish,
                                 badge: m.miss.isEmpty ? "现在就能做" : "\(m.canSub) 味可替") { showDish = $0 }
                    }
                }
                if matches.isEmpty {
                    Text("再勾几样调料，或打开「允许普通超市近似替代」。")
                        .font(.caption).foregroundColor(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle("配料反推")
        .onAppear { state.recordActive() }
        .sheet(isPresented: Binding(get: { showDish != nil }, set: { if !$0 { showDish = nil } })) {
            if let id = showDish { DishDetailView(dishId: id).environmentObject(state) }
        }
    }

    private struct Match { let dish: Dish; let miss: [String]; let canSub: Int }

    private func computeMatches(picked: Set<String>, allowSub: Bool) -> [Match] {
        let allStaples = Set(DataStore.shared.data.staples)
        let common = Logic.commonStaples
        return DataStore.shared.data.dishes.compactMap { d in
            let need = Array(Set(Logic.ingList(d).filter { $0.kind == "辅料（调味）" }
                .map { Logic.stapleKey($0.name) }
                .filter { allStaples.contains($0) && !common.contains($0) }))
            let miss = need.filter { !picked.contains($0) }
            let canSub = allowSub ? miss.filter { !Logic.subFor($0).isEmpty }.count : 0
            let hard = miss.count - canSub
            return hard == 0 ? Match(dish: d, miss: miss, canSub: canSub) : nil
        }
        .sorted { a, b in
            if a.dish.relaxed28 != b.dish.relaxed28 { return a.dish.relaxed28 }
            if a.miss.count != b.miss.count { return a.miss.count < b.miss.count }
            return a.dish.mins < b.dish.mins
        }
    }
}

// MARK: - 菜谱库

struct LibraryView: View {
    @EnvironmentObject var state: AppState
    @State private var query = ""
    @State private var cuisine = ""
    @State private var avail = ""
    @State private var timeFilter = ""
    @State private var showDish: Int? = nil

    private let availOptions = [("", "全部可得性"), ("strict11", "严筛 11 道"), ("relaxed28", "放宽 28 道"), ("first45", "前 45 道"), ("Local", "全料易得"), ("Asian", "需亚超")]
    private let timeOptions = [("", "不限时长"), ("60", "60 分钟内"), ("30", "30 分钟内")]

    var body: some View {
        let cuisines = Array(Set(DataStore.shared.data.dishes.map { $0.cuisine })).sorted()
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let arr = DataStore.shared.data.dishes.filter { d in
            if !cuisine.isEmpty && d.cuisine != cuisine { return false }
            if avail == "strict11" && !d.strict11 { return false }
            if avail == "relaxed28" && !d.relaxed28 { return false }
            if avail == "first45" && !d.first45 { return false }
            if avail == "Local" && d.buyLevel != "Local" { return false }
            if avail == "Asian" && d.buyLevel != "Asian" { return false }
            if timeFilter == "60" && !d.under60 { return false }
            if timeFilter == "30" && d.mins > 30 { return false }
            if !q.isEmpty {
                let hay = ([d.name, d.en, d.cuisine] + d.main + d.sides + d.season).joined(separator: " ").lowercased()
                if !hay.contains(q) { return false }
            }
            return true
        }

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                TextField("搜索中英菜名、菜系或食材", text: $query)
                    .textFieldStyle(.roundedBorder)
                HStack(spacing: 8) {
                    Picker("菜系", selection: $cuisine) {
                        Text("全部菜系").tag("")
                        ForEach(cuisines, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                    Picker("可得性", selection: $avail) {
                        ForEach(Array(availOptions.enumerated()), id: \.offset) { _, o in Text(o.1).tag(o.0) }
                    }
                    .pickerStyle(.menu)
                    Picker("时间", selection: $timeFilter) {
                        ForEach(Array(timeOptions.enumerated()), id: \.offset) { _, o in Text(o.1).tag(o.0) }
                    }
                    .pickerStyle(.menu)
                }
                Text("命中 \(arr.count) / 260 道" + (arr.count > 80 ? "（显示前 80 道）" : ""))
                    .font(.headline)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(arr.prefix(80)) { d in
                        DishCard(dish: d, badge: "#\(d.id) · \(d.cuisine)") { showDish = $0 }
                    }
                }
            }
            .padding()
        }
        .navigationTitle("菜谱库")
        .sheet(isPresented: Binding(get: { showDish != nil }, set: { if !$0 { showDish = nil } })) {
            if let id = showDish { DishDetailView(dishId: id).environmentObject(state) }
        }
    }
}

// MARK: - 注册表单

struct SignupView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var name = ""
    @State private var invite = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("账号（最小收集）") {
                    TextField("邮箱（必填）", text: $email)
                        .keyboardType(.emailAddress).textInputAutocapitalization(.never)
                    TextField("昵称（选填）", text: $name)
                    TextField("邀请码（选填，演示 CTDEMO01）", text: $invite)
                        .textInputAutocapitalization(.never)
                }
                Section {
                    Text("注册即得 8 位个人邀请码；被邀请人自注册之日起 7 个自然日内每日有效活跃，双方各得 \(DataStore.shared.data.pointRules.invite_reward) 积分；满 \(state.persisted.refundThreshold) 分（暂定，运营可调）可申请退还购买 App 的实付金额。")
                        .font(.caption).foregroundColor(.secondary)
                }
            }
            .navigationTitle("注册 / 登录")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        if state.completeSignup(email: email, name: name, inviteCode: invite) { dismiss() }
                    }
                    .disabled(!email.contains("@"))
                }
            }
        }
    }
}

// MARK: - 已学与我的

struct MeView: View {
    @EnvironmentObject var state: AppState
    @State private var showSignup = false
    @State private var receipt = ""
    @State private var showDish: Int? = nil

    var body: some View {
        let u = state.persisted.user
        let rules = DataStore.shared.data.pointRules
        let threshold = state.persisted.refundThreshold
        let balance = u.map { state.pointsOf($0.uid) } ?? 0
        let inv = u.flatMap { uid in state.persisted.invites.first { $0.invitee_uid == uid.uid && $0.status != "invalid" } }
        let refunded = u.map { uid in state.persisted.refunds.contains { $0.uid == uid.uid } } ?? false

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SectionCard(title: u?.name ?? "游客态", subtitle: u == nil ? "不登录也能看今日一菜、默认菜单与菜品详情" : "登录方式：\(u!.provider) · 地区 \(u!.region)") {
                    if let u = u {
                        Text("个人邀请码：\(u.invite_code)").font(.subheadline.weight(.semibold))
                        Text("注册日 \(u.registered_at) · 7 日窗口截止 \(u.active_window_end) · 窗口内活跃 \(u.active_streak)/7 日")
                            .font(.caption).foregroundColor(.secondary)
                        Button("退出登录") { state.logout() }.font(.caption).foregroundColor(.red)
                    } else {
                        Button("注册 / 登录") { showSignup = true }
                            .font(.subheadline.weight(.semibold)).foregroundColor(.white)
                            .padding(.horizontal, 14).padding(.vertical, 8).background(Color.red).cornerRadius(8)
                    }
                }

                SectionCard(title: "已学打卡 \(state.persisted.cooked.count) 道", subtitle: "按日期归档，记录当时选了 A / B / C 哪一档方案") {
                    ForEach(state.persisted.cooked.prefix(20)) { c in
                        HStack {
                            if let d = DataStore.shared.dish(c.dish_id) {
                                Button(d.name) { showDish = d.id }.font(.subheadline)
                            }
                            Spacer()
                            Text(c.date).font(.caption2).foregroundColor(.secondary)
                            TagPill(text: "方案 \(c.plan)", kind: "red")
                            Text(String(repeating: "★", count: c.stars)).font(.caption).foregroundColor(.orange)
                        }
                    }
                    if state.persisted.cooked.isEmpty {
                        Text("还没有打卡记录。到「每日一菜」底部点「我做完了」开始。").font(.caption).foregroundColor(.secondary)
                    }
                }

                SectionCard(title: "地区与隐私", subtitle: "按 IP 预填概略区域，不用精确 GPS") {
                    Picker("所在地区", selection: Binding(get: { state.region }, set: { state.region = $0; state.save() })) {
                        ForEach(DataStore.shared.data.regions) { Text("\($0.code) · \($0.name)").tag($0.code) }
                    }
                    .pickerStyle(.menu)
                    Text("必填只有邮箱与地区；过敏原需单独同意。不收手机号、精确地址、生日、通讯录、精确 GPS、广告 ID。")
                        .font(.caption).foregroundColor(.secondary)
                }

                SectionCard(title: "邀请码、积分与购机款退还", subtitle: "规则 v1.2") {
                    if let inv = inv {
                        let row = "绑定邀请人：\(state.accountName(inv.inviter_uid)) · 注册日起活跃 \(inv.streak)/7 日" + (inv.status == "rewarded" ? " · 已各发 \(inv.reward) 分" : "")
                        Text(row).font(.subheadline)
                        if inv.status != "rewarded" {
                            Button("模拟注册日起 7 日活跃（原型演示）") { state.simulate7DayWindow() }
                                .font(.caption).foregroundColor(.blue)
                        }
                    } else {
                        Text("未绑定邀请人（选填，注册时填邀请码）").font(.caption).foregroundColor(.secondary)
                    }
                    HStack { Text("可用积分余额").font(.subheadline); Spacer(); Text("\(balance)").font(.title3.weight(.bold)).foregroundColor(.red) }
                    HStack { Text("当前退还门槛").font(.caption).foregroundColor(.secondary); Spacer(); Text("\(threshold) 分（暂定，运营可调）").font(.caption) }
                    HStack { Text("达标奖励").font(.caption).foregroundColor(.secondary); Spacer(); Text("双方各 +\(rules.invite_reward) 分").font(.caption) }
                    if let u = u {
                        if refunded {
                            Text("已提交退还申请，积分已冻结，等待后台核验购买凭证。").font(.caption).foregroundColor(.orange)
                        } else if balance >= threshold {
                            TextField("购买凭证订单号 / 收据编号", text: $receipt)
                                .textFieldStyle(.roundedBorder)
                            Button("申请退还购机款（冻结 \(threshold) 分）") {
                                state.submitRefund(receipt: receipt)
                            }
                            .font(.subheadline.weight(.semibold)).foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 8).background(Color.red).cornerRadius(8)
                        } else {
                            Text("还差 \(threshold - balance) 分达到退还门槛").font(.caption).foregroundColor(.secondary)
                        }
                        let mine = state.persisted.ledger.filter { $0.uid == u.uid }
                        if !mine.isEmpty {
                            Divider()
                            Text("积分流水").font(.caption.weight(.semibold)).foregroundColor(.secondary)
                            ForEach(mine.prefix(10)) { l in
                                HStack {
                                    Text(l.d).font(.caption2).foregroundColor(.secondary)
                                    Text(l.note).font(.caption2).lineLimit(1)
                                    Spacer()
                                    Text("\(l.delta > 0 ? "+" : "")\(l.delta)").font(.caption.weight(.semibold))
                                        .foregroundColor(l.delta > 0 ? .red : .secondary)
                                }
                            }
                        }
                    }
                    Text("社媒视频投稿（播放 > \(rules.social_video_min_play) 经验证 +\(rules.social_video_points) 分）规则已登记，后续开放。")
                        .font(.caption2).foregroundColor(.secondary)
                }

                SectionCard(title: "我的评论", subtitle: "提交后仅自己可见，审核通过再公开") {
                    let mine = state.persisted.userComments.filter { $0.uid == u?.uid }
                    if mine.isEmpty {
                        Text("还没有发表评论。").font(.caption).foregroundColor(.secondary)
                    } else {
                        ForEach(mine) { c in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(c.txt).font(.caption).lineLimit(2)
                                    Spacer()
                                    TagPill(text: c.status == "approved" ? "已通过并公开" : (c.status == "rejected" ? "已驳回" : "待审核 · 仅自己可见"),
                                            kind: c.status == "approved" ? "green" : (c.status == "rejected" ? "red" : "Sub"))
                                }
                                if !c.reviewNote.isEmpty { Text("理由：\(c.reviewNote)").font(.caption2).foregroundColor(.red) }
                            }
                        }
                    }
                }

                SectionCard(title: "原型评审入口", subtitle: "仅本地演示，不联网") {
                    Button("进入运营后台（7 个管理视图）") { state.mode = .admin }
                        .font(.subheadline.weight(.semibold)).foregroundColor(.white)
                        .padding(.horizontal, 14).padding(.vertical, 8).background(Color(.label)).cornerRadius(8)
                }
            }
            .padding()
        }
        .navigationTitle("已学与我的")
        .sheet(isPresented: $showSignup) { SignupView().environmentObject(state) }
        .sheet(isPresented: Binding(get: { showDish != nil }, set: { if !$0 { showDish = nil } })) {
            if let id = showDish { DishDetailView(dishId: id).environmentObject(state) }
        }
    }
}
