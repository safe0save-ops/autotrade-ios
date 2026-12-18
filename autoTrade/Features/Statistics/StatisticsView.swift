import Charts
import SwiftUI

struct StatisticsView: View {
    let widgets: Loadable<Widgets>
    let reload: @MainActor () async -> Void

    var body: some View {
        List {
            widgetFeedback(widgets, serviceError: widgets.value?.outgoing?.error, retry: reload)
            if let data = widgets.value?.outgoing, data.error == nil {
                // Обмен мог уйти вчера и попасть в число принятых сегодня.
                Section("Сегодня по Москве") {
                    LabeledContent("Отправлено", value: metric(data.sent))
                    LabeledContent("Принято сегодня", value: metric(data.acceptedToday))
                    LabeledContent("Ожидают ответа из отправленных сегодня", value: metric(data.pending))
                    LabeledContent("Чистый прирост карт", value: metric(data.net))
                }

                Section("Прирост по рангам") {
                    if let balance = data.byRank, !balance.isEmpty {
                        Chart(balance) { item in
                            BarMark(x: .value("Ранг", item.rank), y: .value("Чистый прирост", item.net))
                                .foregroundStyle(item.net >= 0 ? Color.mint : Color.orange)
                                .accessibilityLabel("Ранг \(item.rank)")
                                .accessibilityValue(metric(item.net))
                        }
                        .frame(height: 180)

                        ForEach(balance) { item in
                            LabeledContent(item.rank, value: "Получено \(metric(item.got)) · отдано \(metric(item.gave))")
                        }
                    } else {
                        Text(data.byRank == nil ? "Данные по рангам недоступны" : "Изменений по рангам нет")
                            .foregroundStyle(.secondary)
                    }
                }
            } else if widgets.value != nil, widgets.value?.outgoing == nil {
                ContentUnavailableView("Статистика недоступна", systemImage: "chart.bar.xaxis")
            }
        }
        .navigationTitle("Статистика")
        .refreshable { await reload() }
    }
}
