@MainActor
final class DashboardModel {
    let widgets = Loadable<Widgets>()
    let inventory = Loadable<InventorySummary>()
    let sessions = Loadable<[SessionSummary]>()
    private let api: any DashboardServing

    var activeSessionCount: Int? {
        sessions.value?.filter { $0.status == "active" }.count
    }

    init(api: any DashboardServing) {
        self.api = api
    }

    // Остальные плитки могут загрузиться даже при ошибке сессий.
    func refresh() async {
        async let widgets: Void = reloadWidgets()
        async let inventory: Void = reloadInventory()
        async let sessions: Void = reloadSessions()
        _ = await (widgets, inventory, sessions)
    }

    func reloadWidgets() async {
        await widgets.load(api.widgets)
    }

    func reloadInventory() async {
        await inventory.load(api.inventorySummary)
    }

    func reloadSessions() async {
        await sessions.load(api.sessions)
    }
}
