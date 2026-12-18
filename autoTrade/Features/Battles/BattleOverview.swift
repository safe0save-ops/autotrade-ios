import SwiftUI

struct BattleOverview: View {
    let widgets: Loadable<Widgets>
    let reload: @MainActor () async -> Void

    var body: some View {
        List {
            widgetFeedback(widgets, serviceError: widgets.value?.battle?.error, retry: reload)
            if let data = widgets.value?.battle, data.error == nil {
                Section("Рейтинг") {
                    LabeledContent("ММР сезона", value: metric(data.rating))
                    if let refill = data.nextRefillInMin {
                        LabeledContent("До пополнения энергии", value: "\(metric(refill)) мин")
                    }
                }
                battleWindow("Текущее окно", data.current)
                battleWindow("Предыдущее окно", data.previous)
            } else if widgets.value != nil, widgets.value?.battle == nil {
                ContentUnavailableView("Данные о боях недоступны", systemImage: "bolt.shield")
            }
        }
        .navigationTitle("Бои")
        .refreshable { await reload() }
    }

    private func battleWindow(_ title: String, _ window: Widgets.Battle.Window?) -> some View {
        Section(title) {
            LabeledContent("Изменение ММР", value: metric(window?.mmr))
            LabeledContent("Боёв", value: metric(window?.fights))
            LabeledContent("Побед", value: metric(window?.wins))
        }
    }
}
