import SwiftUI

struct SessionsView: View {
    let sessions: Loadable<[SessionSummary]>
    let reload: @MainActor () async -> Void

    var body: some View {
        List {
            if let error = sessions.error {
                LoadErrorView(title: "Сессии не загрузились", message: error, retry: reload)
            } else if sessions.value == nil {
                ProgressView("Загрузка сессий")
            }

            if let sessions = sessions.value {
                if sessions.isEmpty {
                    ContentUnavailableView("Сессий пока нет", systemImage: "clock")
                }

                ForEach(sessions) { session in
                    NavigationLink {
                        List {
                            LabeledContent("Статус", value: session.statusLabel)
                            LabeledContent("Отправлено", value: metric(session.sentTotal))
                            LabeledContent("Принято", value: metric(session.accepted))
                            LabeledContent("Ожидают ответа", value: metric(session.pending))
                        }
                        .navigationTitle("Сессия №\(session.id)")
                    } label: {
                        LabeledContent("Сессия №\(session.id)", value: session.statusLabel)
                    }
                    .accessibilityIdentifier("sessions.\(session.id)")
                }
            }
        }
        .navigationTitle("Сессии")
        .refreshable { await reload() }
    }
}
