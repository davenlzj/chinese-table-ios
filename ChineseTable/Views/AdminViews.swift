import SwiftUI

// MARK: - 后台：Dish 主数据

struct AdminDishView: View {
    @EnvironmentObject var state: AppState
    @State private var query = ""
    @State private var cuisine = ""
    @State private var showDish: Int? = nil

    var body: some View {
        let cuisines = Array(Set(DataStore.shared.data.dishes.map { $0.cuisine })).sorted()
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let arr = DataStore.shared.data.dishes.filter { d in
            if !cuisine.isEmpty && d.cuisine != cuisine { return false }
            if !q.isEmpty && !(d.name + d.en + d.cuisine).lowercased().contains(q) { return false }
            return true
        }
        VStack(spacing: 10) {
            HStack {
                TextField("搜索菜品 #ID / 中英菜名", text: $query).textFieldStyle(.roundedBorder)
                Picker("菜系", selection: $cuisine) {
                    Text("全部菜系").tag("")
                    ForEach(cuisines, id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.menu)
            }
            HStack {
                TagPill(text: "260 道主数据", kind: "green")
                TagPill(text: "严筛 \(DataStore.shared.data.dishes.filter { $0.strict11 }.count) 道", kind: "Local")
                TagPill(text: "放宽 \(DataStore.shared.data.dishes.filter { $0.relaxed28 }.count) 道", kind: "Sub")
                TagPill(text: "量化语音 \(DataStore.shared.data.dishes.filter { $0.audio != nil }.count) 道", kind: "green")
                Spacer()
            }
            List(arr) { d in
                Button {
                    showDish = d.id
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("#\(d.id) \(d.name)").font(.subheadline.weight(.semibold))
                            Spacer()
                            TagPill(text: "v\(d.contentVersion)", kind: "neutral")
                        }
                        Text("\(d.cuisine) · \(d.en) · \(d.mins) 分钟 · \(d.allergens)")
                            .font(.caption).foregroundColor(.secondary)
                        HStack {
                            if d.strict11 { TagPill(text: "严筛 11", kind: "Local") }
                            if d.relaxed28 { TagPill(text: "放宽 28", kind: "Sub") }
                            if d.audio != nil { TagPill(text: "中英语音", kind: "green") }
                            if d.video != nil { TagPill(text: "评审视频", kind: "Sub") }
                            TagPill(text: "\(d.steps.count) 步", kind: "neutral")
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
        .padding()
        .navigationTitle("Dish 主数据")
        .sheet(isPresented: Binding(get: { showDish != nil }, set: { if !$0 { showDish = nil } })) {
            if let id = showDish { DishDetailView(dishId: id).environmentObject(state) }
        }
    }
}

// MARK: - 后台：每日一菜排期

struct AdminFeatureView: View {
    var body: some View {
        List(DataStore.shared.data.features) { f in
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    TagPill(text: f.date, kind: "Sub")
                    Text(f.status).font(.caption2).foregroundColor(.green)
                    Spacer()
                    Text("dish #\(f.dish_id) · v\(f.dish_version) · \(f.editor)")
                        .font(.caption2).foregroundColor(.secondary)
                }
                Text(f.title).font(.subheadline.weight(.semibold))
                Text(f.lead).font(.caption).foregroundColor(.secondary).lineLimit(2)
            }
            .padding(.vertical, 4)
        }
        .listStyle(.plain)
        .navigationTitle("每日一菜排期")
    }
}

// MARK: - 后台：每日菜单配置

struct AdminMenuView: View {
    @EnvironmentObject var state: AppState
    @State private var dateFilter = ""

    var body: some View {
        let dates = Array(Set(DataStore.shared.data.menus.map { $0.date })).sorted()
        let arr = state.allMenus.filter { dateFilter.isEmpty || $0.date == dateFilter }
        VStack(spacing: 8) {
            Picker("日期", selection: $dateFilter) {
                Text("全部日期").tag("")
                ForEach(dates, id: \.self) { Text($0).tag($0) }
            }.pickerStyle(.menu)
            List(arr) { m in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        TagPill(text: m.date, kind: "Sub")
                        TagPill(text: m.region_code, kind: m.region_code == "DEFAULT" ? "neutral" : "green")
                        Spacer()
                        Text(m.status).font(.caption2).foregroundColor(.secondary)
                        if m.region_code != "DEFAULT" {
                            Button(state.persisted.menuBanned.contains(m.id) ? "恢复" : "屏蔽") {
                                if state.persisted.menuBanned.contains(m.id) {
                                    state.persisted.menuBanned.removeAll { $0 == m.id }
                                } else {
                                    state.persisted.menuBanned.append(m.id)
                                }
                                state.save()
                            }
                            .font(.caption2).foregroundColor(.red)
                        }
                    }
                    Text(m.title).font(.subheadline.weight(.semibold))
                    let summary = m.items.map { item -> String in
                        let dname = item.dish_id.map { id -> String in
                            DataStore.shared.dish(id)?.name ?? "#\(id)"
                        } ?? item.custom
                        return "\(item.slot)：\(dname)"
                    }
                    Text(summary.joined(separator: " / "))
                        .font(.caption).foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
            .listStyle(.plain)
        }
        .padding()
        .navigationTitle("每日菜单配置")
    }
}

// MARK: - 后台：购买方案与阶段

struct AdminPlanView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        List {
            Section("阶段开关") {
                HStack { Text("阶段一：只做咨询，不建购物车与配送"); Spacer(); TagPill(text: "已启用", kind: "green") }
                HStack { Text("阶段二：购买转化与履约"); Spacer(); TagPill(text: "预留", kind: "neutral") }
                HStack { Text("社会化登录 / Apple 登录"); Spacer(); TagPill(text: "待接后端", kind: "Sub") }
            }
            Section("三档购买方案口径") {
                Text("A 档：0 次亚超，全部本地替代（需替换味数按 Asian / Hard 口径计算）").font(.subheadline)
                Text("B 档：1 次亚超一次买齐，默认推荐，底料复用率最高").font(.subheadline)
                Text("C 档：0 次亚超，按当前地区跳转线上中超，站外成交").font(.subheadline)
            }
            Section("当前地区渠道（\(state.region) · \(DataStore.shared.regionName(state.region))）") {
                ForEach(DataStore.shared.channelsFor(state.region), id: \.self) { Text($0).font(.caption) }
            }
            Section("内容形态与版权边界") {
                Text(DataStore.shared.data.pointRules.content_form).font(.caption).foregroundColor(.secondary)
                Text("B 站视频不下载、不翻录、不换配音伪原创；正式上线替换为自拍或已授权素材。").font(.caption).foregroundColor(.secondary)
            }
            Section("后台资料") {
                HStack { Text("Alibaba 供应商"); Spacer(); Text("\(DataStore.shared.data.suppliers.count) 家").foregroundColor(.secondary) }
                HStack { Text("商品货源"); Spacer(); Text("\(DataStore.shared.data.products.count) 条").foregroundColor(.secondary) }
                HStack { Text("辅料购买指南"); Spacer(); Text("\(DataStore.shared.data.seasonings.count) 味").foregroundColor(.secondary) }
            }
        }
        .navigationTitle("购买方案与阶段")
    }
}

// MARK: - 后台：埋点与用户

struct AdminInsightView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        let m = state.persisted.metrics
        List {
            Section("交互埋点（本地演示态）") {
                HStack { Text("方案选择 A / B / C"); Spacer(); Text("\(m.planPick["A"] ?? 0) / \(m.planPick["B"] ?? 0) / \(m.planPick["C"] ?? 0)") }
                HStack { Text("配料反推使用次数"); Spacer(); Text("\(m.pantryUse)") }
                HStack { Text("每日一菜浏览"); Spacer(); Text("\(m.featureView)") }
                HStack { Text("打卡完成"); Spacer(); Text("\(m.done)") }
                HStack { Text("替代提示点击"); Spacer(); Text("\(m.subClick)") }
                HStack { Text("渠道点击"); Spacer(); Text("\(m.channelClick.values.reduce(0, +))") }
            }
            Section("账号（\(state.persisted.accounts.count)）") {
                ForEach(Array(state.persisted.accounts.values.sorted { $0.uid < $1.uid })) { a in
                    VStack(alignment: .leading) {
                        Text("\(a.name) · \(a.provider)").font(.subheadline.weight(.semibold))
                        Text("uid \(a.uid) · 邀请码 \(a.invite_code) · 活跃 \(a.active_dates.count) 天 · 积分 \(state.pointsOf(a.uid))")
                            .font(.caption).foregroundColor(.secondary)
                    }
                }
            }
            Section("UGC 统计") {
                HStack { Text("待审核"); Spacer(); Text("\(state.pendingComments().count)") }
                HStack { Text("已提交评论总数"); Spacer(); Text("\(state.persisted.userComments.count)") }
                HStack { Text("社媒视频投稿登记（未发分）"); Spacer(); Text("\(state.persisted.socialSubs.count)") }
            }
        }
        .navigationTitle("埋点与用户")
    }
}

// MARK: - 后台：UGC 审核

struct AdminReviewView: View {
    @EnvironmentObject var state: AppState
    @State private var rejectNote = ""

    var body: some View {
        let pending = state.pendingComments()
        List {
            if pending.isEmpty {
                Text("待审队列已清空").font(.subheadline).foregroundColor(.secondary)
            }
            ForEach(pending) { c in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(c.u).font(.subheadline.weight(.semibold))
                        TagPill(text: c.tag, kind: "Sub")
                        TagPill(text: "方案 \(c.plan)", kind: "neutral")
                        Spacer()
                        Text("dish #\(c.dish_id) · \(c.d)").font(.caption2).foregroundColor(.secondary)
                    }
                    Text(c.txt).font(.subheadline)
                    ForEach(c.photos, id: \.self) { p in
                        if let data = Data(base64Encoded: p), let img = UIImage(data: data) {
                            Image(uiImage: img).resizable().scaledToFit().frame(maxHeight: 160).cornerRadius(8)
                        }
                    }
                    HStack {
                        Button("通过并公开") { state.reviewComment(cid: c.cid, approve: true) }
                            .font(.caption.weight(.semibold)).foregroundColor(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6).background(Color.green).cornerRadius(8)
                        Button("驳回") { state.reviewComment(cid: c.cid, approve: false, note: rejectNote) }
                            .font(.caption.weight(.semibold)).foregroundColor(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6).background(Color.red).cornerRadius(8)
                        TextField("驳回理由", text: $rejectNote).textFieldStyle(.roundedBorder)
                    }
                }
                .padding(.vertical, 6)
            }
            Section("最近已处理") {
                ForEach(state.persisted.userComments.filter { $0.status != "pending" }.prefix(10)) { c in
                    HStack {
                        Text(c.u).font(.caption.weight(.semibold))
                        Text(c.txt).font(.caption).lineLimit(1)
                        Spacer()
                        TagPill(text: c.status == "approved" ? "已通过" : "已驳回", kind: c.status == "approved" ? "green" : "red")
                    }
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("UGC 审核")
    }
}

// MARK: - 后台：邀请与积分

struct AdminPointsView: View {
    @EnvironmentObject var state: AppState
    @State private var thresholdText = "1000"

    var body: some View {
        let rules = DataStore.shared.data.pointRules
        List {
            Section("规则参数（v1.2）") {
                HStack { Text("7 日活跃口径"); Spacer(); Text("自注册之日起 7 个自然日 (registration_7d)").font(.caption) }
                HStack { Text("达标奖励"); Spacer(); Text("被邀请人 +\(rules.invite_reward) / 邀请人 +\(rules.invite_reward)") }
                HStack { Text("社媒视频（后续）"); Spacer(); Text("播放 > \(rules.social_video_min_play) 经验证 +\(rules.social_video_points)").font(.caption) }
                HStack { Text("演示邀请码"); Spacer(); Text(rules.invite_code_demo) }
                HStack { Text("退款门槛默认"); Spacer(); Text("\(rules.refund_threshold_default) 分") }
                HStack {
                    Text("当前退款门槛").font(.subheadline)
                    Spacer()
                    TextField("分值", text: $thresholdText)
                        .keyboardType(.numberPad)
                        .frame(width: 70)
                        .textFieldStyle(.roundedBorder)
                    Button("保存") {
                        if let v = Int(thresholdText) { state.setRefundThreshold(v) }
                    }
                    .font(.caption.weight(.semibold)).foregroundColor(.white)
                    .padding(.horizontal, 10).padding(.vertical, 6).background(Color.red).cornerRadius(8)
                }
                Text("调整只影响新提交的退款申请；已冻结的不回溯。").font(.caption2).foregroundColor(.secondary)
            }
            Section("邀请关系（\(state.persisted.invites.count)）") {
                ForEach(state.persisted.invites) { inv in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("\(state.accountName(inv.inviter_uid)) → \(state.accountName(inv.invitee_uid))")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            TagPill(text: inv.status == "rewarded" ? "已奖励" : "进行中", kind: inv.status == "rewarded" ? "green" : "Sub")
                        }
                        Text("注册日 \(inv.registered_at ?? "-") · 窗口截止 \(inv.window_end) · 活跃 \(inv.streak)/7 日（共 \(inv.active_dates.count) 天）")
                            .font(.caption).foregroundColor(.secondary)
                    }
                }
                if state.persisted.invites.isEmpty { Text("暂无邀请关系").font(.caption).foregroundColor(.secondary) }
            }
            Section("退款申请（\(state.persisted.refunds.count)）") {
                ForEach(state.persisted.refunds) { r in
                    VStack(alignment: .leading) {
                        HStack { Text(r.user).font(.subheadline.weight(.semibold)); Spacer(); TagPill(text: r.status == "pending" ? "待核验" : r.status, kind: "Sub") }
                        Text("单号 \(r.id) · 凭证 \(r.receipt) · 冻结 \(r.points) 分 · \(r.d)").font(.caption).foregroundColor(.secondary)
                    }
                }
                if state.persisted.refunds.isEmpty { Text("暂无退款申请").font(.caption).foregroundColor(.secondary) }
            }
        }
        .navigationTitle("邀请与积分")
        .onAppear { thresholdText = "\(state.persisted.refundThreshold)" }
    }
}
