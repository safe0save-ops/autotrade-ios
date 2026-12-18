import Foundation
import SwiftUI

struct TowerOverview: View {
    let widgets: Loadable<Widgets>
    let api: any DashboardServing
    let reload: @MainActor () async -> Void
    // Сводка уже есть на главной. Походы грузим при открытии башни.
    @State private var journal = Loadable<[TowerRun]>()

    var body: some View {
        List {
            widgetFeedback(widgets, serviceError: widgets.value?.tower?.error, retry: reload)
            if let data = widgets.value?.tower, data.error == nil {
                Section("Сезон") {
                    LabeledContent("Текущий этаж", value: metric(data.floor))
                    LabeledContent("Пройдено этажей", value: metric(data.season?.floors))
                    LabeledContent("Место", value: metric(data.season?.rank))
                }
            } else if widgets.value != nil, widgets.value?.tower == nil {
                ContentUnavailableView("Сводка башни недоступна", systemImage: "building.columns")
            }

            Section("Последние походы") {
                if let error = journal.error {
                    LoadErrorView(title: "Журнал не загрузился", message: error, retry: reloadJournal)
                } else if journal.value == nil {
                    ProgressView("Загрузка походов")
                }

                if let runs = journal.value {
                    if runs.isEmpty {
                        Text("Походов пока нет").foregroundStyle(.secondary)
                    }
                    ForEach(runs) { run in
                        VStack(alignment: .leading, spacing: 6) {
                            LabeledContent("Поход №\(run.id)", value: run.statusLabel)
                            if let before = run.floorBefore {
                                let floors = run.floorAfter.map { "\(before) → \($0)" } ?? String(before)
                                Text("Этаж: \(floors)")
                            }
                            if let duration = run.durationMin { Text("Длительность: \(metric(duration)) мин") }
                            if let crystals = run.crystals { Text("Кристаллов: \(metric(crystals))") }
                            if let startedAt = run.startedAt,
                               let date = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(startedAt))
                                ?? (try? Date.ISO8601FormatStyle().parse(startedAt)) {
                                Text(date.formatted(date: .abbreviated, time: .shortened))
                            }
                        }
                        .font(.subheadline)
                        .padding(.vertical, 4)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .navigationTitle("Башня")
        .task { if journal.value == nil { await reloadJournal() } }
        .refreshable {
            async let summary: Void = reload()
            async let history: Void = reloadJournal()
            _ = await (summary, history)
        }
    }

    private func reloadJournal() async {
        await journal.load(api.towerRuns)
    }
}
