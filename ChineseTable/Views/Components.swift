import SwiftUI
import WebKit
import AVKit
import PhotosUI

// MARK: - 通用小组件

struct TagPill: View {
    let text: String
    var kind: String = "neutral"

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(kindColor.opacity(0.14))
            .foregroundColor(kindColor)
            .clipShape(Capsule())
    }

    private var kindColor: Color {
        switch kind {
        case "Local", "green": return .green
        case "Sub", "sub": return .blue
        case "Asian", "Intl", "asian", "neutral": return .orange
        case "Hard", "red": return .red
        default: return .secondary
        }
    }
}

struct BundleImage: View {
    let path: String
    var height: CGFloat = 180
    var contentMode: ContentMode = .fill

    var body: some View {
        Group {
            if let img = DataStore.shared.image(path) {
                Image(uiImage: img)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                ZStack {
                    Color(.systemBrown).opacity(0.12)
                    Image(systemName: "photo").font(.largeTitle).foregroundColor(.brown.opacity(0.4))
                }
            }
        }
        .frame(height: height)
        .clipped()
        .cornerRadius(10)
    }
}

struct SectionCard<Content: View>: View {
    let title: String
    let subtitle: String
    let content: Content

    init(title: String, subtitle: String = "", @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.headline)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.caption).foregroundColor(.secondary)
                }
                Spacer()
            }
            content
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
}

// MARK: - 视频评审占位（B 站官方 iframe）

struct BilibiliWebView: UIViewRepresentable {
    let bvid: String

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.scrollView.isScrollEnabled = false
        web.backgroundColor = .black
        let url = URL(string: "https://player.bilibili.com/player.html?bvid=\(bvid)&page=1&danmaku=0&autoplay=0")!
        web.load(URLRequest(url: url))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct VideoBox: View {
    let video: Video
    let coverPath: String
    @State private var playing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if playing {
                BilibiliWebView(bvid: video.bvid)
                    .frame(height: 220)
                    .cornerRadius(10)
            } else {
                HStack(spacing: 12) {
                    ZStack(alignment: .bottomTrailing) {
                        BundleImage(path: coverPath, height: 88)
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.white)
                            .shadow(radius: 3)
                            .padding(6)
                        Text(video.duration)
                            .font(.caption2).foregroundColor(.white)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(Color.black.opacity(0.65))
                            .cornerRadius(4)
                            .padding([.bottom, .trailing], 4)
                    }
                    .frame(width: 145, height: 88)
                    .onTapGesture { playing = true }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(video.title).font(.subheadline.weight(.semibold)).lineLimit(2)
                        Text("B站 UP：\(video.author) · \(formatPlay(video.play)) 播放")
                            .font(.caption).foregroundColor(.secondary)
                        Text("点左侧播放（原型评审占位，正式上线替换）")
                            .font(.caption2).foregroundColor(.orange)
                    }
                    Spacer()
                }
                .padding(10)
                .background(Color(.systemBackground))
                .cornerRadius(10)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(.separator), lineWidth: 1))
            }
        }
    }

    private func formatPlay(_ n: Double) -> String {
        n >= 10000 ? String(format: "%.1f 万", n / 10000) : "\(Int(n))"
    }
}

// MARK: - 自有中英语音

struct AudioPlayerRepresentable: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let vc = AVPlayerViewController()
        let player = AVPlayer(url: url)
        context.coordinator.player = player
        vc.player = player
        return vc
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var player: AVPlayer? }
}

struct AudioBox: View {
    let asset: AudioAsset
    let language: String
    @State private var showScript = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("听\(language)讲解").font(.subheadline.weight(.semibold))
                TagPill(text: "量化步骤", kind: "green")
                Spacer()
                Text("\(asset.sec / 60) 分 \(asset.sec % 60) 秒 · 自有解说稿＋合成语音")
                    .font(.caption2).foregroundColor(.secondary)
            }
            if let url = DataStore.shared.bundleURL(asset.audio) {
                AudioPlayerRepresentable(url: url)
                    .frame(height: 56)
            }
            let script = DataStore.shared.subtitleText(asset.vtt)
            if !script.isEmpty {
                DisclosureGroup("查看字幕文稿", isExpanded: $showScript) {
                    Text(script).font(.caption).foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.caption)
            }
        }
        .padding(12)
        .background(language == "英文" ? Color(.secondarySystemBackground) : Color(.systemBlue).opacity(0.06))
        .cornerRadius(10)
    }
}

// MARK: - 食材、购买方案、步骤

struct IngredientGroups: View {
    let dish: Dish
    @Binding var plan: String

    var body: some View {
        SectionCard(title: "食材与配料", subtitle: "用量全部写成克和毫升，不出现「适量」「少许」") {
            ForEach(Array(groups.enumerated()), id: \.offset) { _, g in
                let title = g.0
                let list = g.1
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(title).font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(list.filter { $0 != "无" }.count) 项").font(.caption).foregroundColor(.secondary)
                    }
                    ForEach(Array(list.enumerated()), id: \.offset) { idx, name in
                        HStack(spacing: 6) {
                            Text(name).font(.subheadline)
                            Spacer()
                            if name == "无" {
                                Text("—").font(.caption).foregroundColor(.secondary)
                                TagPill(text: "Local", kind: "Local")
                            } else {
                                let tag = Logic.classify(name)
                                let sub = (tag == "Asian" || tag == "Hard") && plan == "A" ? Logic.subFor(name) : ""
                                if !sub.isEmpty {
                                    Text("→ \(sub)").font(.caption2).foregroundColor(.blue).lineLimit(1)
                                }
                                Text(Logic.qtyOf(name, idx: idx)).font(.caption).foregroundColor(.secondary)
                                TagPill(text: tagLabel(tag, planA: plan == "A"), kind: (tag == "Asian" || tag == "Hard") && plan == "A" ? "Sub" : tag)
                            }
                        }
                        .padding(.vertical, 3)
                        Divider().opacity(0.35)
                    }
                }
            }
        }
    }

    private var groups: [(String, [String])] {
        [("主料", dish.main), ("配菜", dish.sides.isEmpty ? ["无"] : dish.sides), ("辅料（调味）", dish.season)]
    }

    private func tagLabel(_ tag: String, planA: Bool) -> String {
        if (tag == "Asian" || tag == "Hard") && planA { return "Substitute" }
        switch tag {
        case "Local": return "Local"
        case "Intl": return "Intl aisle"
        case "Asian": return "Asian grocery"
        case "Hard": return "Hard to find"
        default: return tag
        }
    }
}

struct PlanSection: View {
    let dish: Dish
    @Binding var plan: String
    @EnvironmentObject var state: AppState

    var body: some View {
        let result = Logic.buildPlan(dish, plan: plan, region: state.region)
        SectionCard(title: "购买食材、配料的方案建议", subtitle: "阶段一：只做咨询，不建购物车") {
            HStack(spacing: 6) {
                ForEach(["A", "B", "C"], id: \.self) { p in
                    Button {
                        state.plan = p
                        if state.persisted.user != nil { state.recordActive() }
                    } label: {
                        Text("方案 \(p)")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(plan == p ? Color(.label) : Color(.tertiarySystemBackground))
                            .foregroundColor(plan == p ? Color(.systemBackground) : .primary)
                            .cornerRadius(8)
                    }
                }
            }
            Text(result.title).font(.subheadline.weight(.medium))
            ForEach(Array(result.summary.enumerated()), id: \.offset) { _, c in
                HStack { Text(c.0).font(.caption).foregroundColor(.secondary); Spacer(); Text(c.1).font(.caption.weight(.semibold)) }
            }
            Divider()
            ForEach(result.rows, id: \.name) { r in
                VStack(alignment: .leading, spacing: 2) {
                    HStack { Text(r.name).font(.subheadline.weight(.semibold)); Spacer(); Text(r.note).font(.caption2).foregroundColor(.secondary) }
                    Text(r.detail).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 3)
            }
            if !result.channels.isEmpty {
                Divider()
                Text("购买渠道").font(.caption.weight(.semibold)).foregroundColor(.secondary)
                ForEach(Array(result.channels.enumerated()), id: \.offset) { _, c in
                    HStack { Text(c.0).font(.caption); Spacer(); Text(c.1).font(.caption2).foregroundColor(.secondary) }
                }
            }
        }
    }
}

struct StepsSection: View {
    let dish: Dish
    @Binding var currentStep: Int
    @StateObject private var timer = StepTimer()

    var body: some View {
        SectionCard(title: "步骤与实操视频", subtitle: "火候与时长均已量化；视频为原型评审占位") {
            if let st = dish.steps.indices.contains(currentStep) ? dish.steps[currentStep] : nil {
                HStack {
                    Text(st.vt).font(.caption.weight(.semibold))
                    Spacer()
                    Text(st.sec).font(.caption).foregroundColor(.secondary)
                }
                .padding(8)
                .background(Color(.tertiarySystemBackground))
                .cornerRadius(8)
            }
            ForEach(Array(dish.steps.enumerated()), id: \.offset) { idx, s in
                HStack(alignment: .top, spacing: 10) {
                    Text(String(format: "%02d", idx + 1))
                        .font(.caption.weight(.bold)).foregroundColor(.white)
                        .frame(width: 24, height: 24)
                        .background(currentStep == idx ? Color.red : Color.gray)
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(s.t).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Text("\(s.m) · \(s.sec)").font(.caption).foregroundColor(.secondary)
                            if s.timer > 0 {
                                Button("⏱ 计时 \(timer.activeIdx == idx ? "\(timer.remain)s" : "\(s.timer)s")") {
                                    timer.toggle(seconds: s.timer, idx: idx)
                                }
                                .font(.caption2).foregroundColor(.red)
                            }
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, 6)
                .contentShape(Rectangle())
                .onTapGesture { currentStep = idx }
            }
        }
    }
}

final class StepTimer: ObservableObject {
    @Published var activeIdx: Int? = nil
    @Published var remain: Int = 0
    private var work: Timer?

    func toggle(seconds: Int, idx: Int) {
        if activeIdx == idx {
            stop()
            return
        }
        stop()
        activeIdx = idx
        remain = seconds
        var left = seconds
        work = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] t in
            guard let self = self else { t.invalidate(); return }
            left -= 1
            DispatchQueue.main.async {
                if left <= 0 || self.activeIdx != idx {
                    t.invalidate()
                    self.stop()
                } else {
                    self.remain = left
                }
            }
        }
    }

    func stop() {
        work?.invalidate()
        work = nil
        activeIdx = nil
        remain = 0
    }

    deinit { work?.invalidate() }
}

// MARK: - 评论与照片

struct CommentSection: View {
    let dishId: Int
    @EnvironmentObject var state: AppState
    @State private var text = ""
    @State private var tag = "替代成功"
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var photoData: [Data] = []
    @State private var showSignup = false

    private let tags = ["替代成功", "火候", "买料渠道", "翻车"]

    var body: some View {
        SectionCard(title: "做菜评价与交流", subtitle: "注册后发评论＋照片，提交后仅自己可见，审核通过再公开") {
            let list = state.visibleComments(for: dishId, admin: state.mode == .admin)
            if list.isEmpty {
                Text("还没有评论。").font(.caption).foregroundColor(.secondary)
            } else {
                ForEach(list, id: \.cid) { c in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(c.u).font(.caption.weight(.semibold))
                            TagPill(text: c.tag, kind: "neutral")
                            TagPill(text: "方案 \(c.plan)", kind: "sub")
                            Spacer()
                            Text(c.d).font(.caption2).foregroundColor(.secondary)
                        }
                        Text(c.txt).font(.subheadline)
                        ForEach(Array(c.photos.enumerated()), id: \.offset) { _, p in
                            if let data = Data(base64Encoded: p), let img = UIImage(data: data) {
                                Image(uiImage: img).resizable().scaledToFit().frame(maxHeight: 180).cornerRadius(8)
                            } else if let img = DataStore.shared.image(p) {
                                Image(uiImage: img).resizable().scaledToFit().frame(maxHeight: 180).cornerRadius(8)
                            }
                        }
                        if c.status == "pending" {
                            Text("待审核 · 仅自己可见").font(.caption2).foregroundColor(.orange)
                        } else if c.status == "rejected" {
                            Text("已驳回：\(c.reviewNote) · 仅自己可见").font(.caption2).foregroundColor(.red)
                        }
                    }
                    .padding(8)
                    .background(Color(.tertiarySystemBackground))
                    .cornerRadius(8)
                }
            }

            Divider()
            if state.persisted.user == nil {
                Button("注册后写评论 / 传照片") { showSignup = true }
                    .font(.subheadline.weight(.semibold)).foregroundColor(.red)
                    .sheet(isPresented: $showSignup) { SignupView().environmentObject(state) }
            } else {
                HStack {
                    Text("标签").font(.caption).foregroundColor(.secondary)
                    Picker("标签", selection: $tag) {
                        ForEach(tags, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                TextEditor(text: $text)
                    .frame(height: 70)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(.separator)))
                HStack {
                    PhotosPicker(selection: $pickerItems, maxSelectionCount: 3, matching: .images) {
                        Label("附做菜照片 \(photoData.isEmpty ? "" : "(\(photoData.count))")", systemImage: "photo")
                            .font(.caption)
                    }
                    .onChange(of: pickerItems) { items in
                        Task { @MainActor in
                            var loaded: [Data] = []
                            for item in items {
                                if let data = try? await item.loadTransferable(type: Data.self) { loaded.append(data) }
                            }
                            self.photoData = loaded
                        }
                    }
                    Spacer()
                    Button("提交待审核") {
                        let encoded = photoData.map { $0.base64EncodedString() }
                        if state.submitComment(dishId: dishId, tag: tag, plan: state.plan, text: text, photos: encoded) {
                            text = ""; photoData = []; pickerItems = []
                        }
                    }
                    .font(.caption.weight(.semibold)).foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Color.red).cornerRadius(8)
                }
            }
        }
    }
}

// MARK: - 菜谱详情共用内容

struct DishContent: View {
    let dish: Dish
    @EnvironmentObject var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            BundleImage(path: dish.img, height: 200)
            HStack(spacing: 6) {
                Text("⏱ \(dish.mins) 分钟").font(.caption)
                TagPill(text: dish.cuisine, kind: "neutral")
                if dish.strict11 { TagPill(text: "严筛 11 道", kind: "Local") }
                else if dish.relaxed28 { TagPill(text: "放宽 28 道", kind: "Sub") }
                else { TagPill(text: "全量入库", kind: "neutral") }
                TagPill(text: "过敏原 \(dish.allergens)", kind: "neutral")
            }
            if let video = dish.video {
                VideoBox(video: video, coverPath: dish.img)
            }
            if let en = dish.audio { AudioBox(asset: en, language: "英文") }
            if let cn = dish.audio_cn { AudioBox(asset: cn, language: "中文") }
            IngredientGroups(dish: dish, plan: Binding(
                get: { state.plan },
                set: { state.plan = $0 }
            ))
            StepsSection(dish: dish, currentStep: Binding(
                get: { state.currentStep },
                set: { state.currentStep = $0 }
            ))
            PlanSection(dish: dish, plan: Binding(
                get: { state.plan },
                set: { state.plan = $0 }
            ))
            CommentSection(dishId: dish.id)
            Text("原型评审口径：配图与嵌入视频均为占位素材，版权归原作者／平台；正式上线替换为自拍或已授权素材，不下载、不翻录、不换配音伪原创。")
                .font(.caption2).foregroundColor(.secondary)
        }
    }
}

struct ToastModifier: ViewModifier {
    @Binding var text: String?
    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let text = text {
                Text(text)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Color.black.opacity(0.82))
                    .cornerRadius(10)
                    .padding(.bottom, 80)
                    .transition(.opacity)
            }
        }
    }
}
