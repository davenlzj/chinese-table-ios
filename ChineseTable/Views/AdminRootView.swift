import SwiftUI

struct AdminRootView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationStack {
            List {
                Section("内容主数据") {
                    NavigationLink("Dish 主数据（\(DataStore.shared.data.dishes.count) 道）") {
                        AdminDishView()
                    }
                    NavigationLink("每日一菜排期（\(DataStore.shared.data.features.count) 天）") {
                        AdminFeatureView()
                    }
                    NavigationLink("每日菜单配置（\(state.allMenus.count) 份）") {
                        AdminMenuView()
                    }
                    NavigationLink("购买方案与阶段") {
                        AdminPlanView()
                    }
                }
                Section("运营与用户") {
                    NavigationLink("UGC 审核 · 待审 \(state.pendingComments().count) 条") {
                        AdminReviewView()
                    }
                    NavigationLink("邀请与积分") {
                        AdminPointsView()
                    }
                    NavigationLink("埋点与用户") {
                        AdminInsightView()
                    }
                }
                Section("原型说明") {
                    Text("后台数据保存在本机 UserDefaults，供评审演示；正式上线需接服务端账号、审核队列、积分幂等与购买凭证核验。")
                        .font(.caption).foregroundColor(.secondary)
                }
            }
            .navigationTitle("运营后台 · 原型")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("回用户端") { state.mode = .user }
                }
            }
        }
    }
}
