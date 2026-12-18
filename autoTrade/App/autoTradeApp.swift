import SwiftUI

@main
struct autoTradeApp: App {
    @State private var connection: ServerConnection?
    @State private var showingSettings = false
    @State private var connectionRevision = 0

    var body: some Scene {
        WindowGroup {
            Group {
                if let connection {
                    let client = AutoTradeHTTPClient(baseURL: connection.url, accessKey: connection.accessKey)
                    DashboardView(inventoryAPI: HTTPInventoryAPI(client: client),
                                  dashboardAPI: HTTPDashboardAPI(client: client), isDemo: false,
                                  openSettings: openSettings)
                } else {
                    DashboardView(inventoryAPI: DemoAPI(), dashboardAPI: DemoAPI(), isDemo: true,
                                  openSettings: openSettings)
                }
            }
            // Открываем главную заново, чтобы экраны взяли новый клиент.
            .id(connectionRevision)
            .sheet(isPresented: $showingSettings) {
                ConnectionSettingsView(connection: connection, onApply: updateConnection)
            }
            .preferredColorScheme(.dark)
            .tint(.mint)
        }
    }

    private func openSettings() {
        showingSettings = true
    }

    private func updateConnection(_ newConnection: ServerConnection?) {
        guard newConnection != connection else { return }
        connection = newConnection
        connectionRevision += 1
    }
}
