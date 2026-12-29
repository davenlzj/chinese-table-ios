import SwiftUI

struct DishDetailView: View {
    let dishId: Int
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationStack {
            ScrollView {
                if let d = DataStore.shared.dish(dishId) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("DISH MASTER DATA · 结构化唯一事实源 · #\(d.id)")
                            .font(.caption2).foregroundColor(.secondary)
                        Text("\(d.name)  \(d.en)")
                            .font(.title2.weight(.bold))
                        DishContent(dish: d)
                            .padding(.bottom, 20)
                    }
                    .padding()
                }
            }
            .navigationTitle(DataStore.shared.dish(dishId)?.name ?? "菜品详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
