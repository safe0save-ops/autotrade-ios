import Foundation
import SwiftUI

struct DashboardView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var model: DashboardModel
    let inventoryAPI: any InventoryServing
    let dashboardAPI: any DashboardServing
    let isDemo: Bool
    let openSettings: () -> Void

    init(
        inventoryAPI: any InventoryServing, dashboardAPI: any DashboardServing,
        isDemo: Bool, openSettings: @escaping () -> Void
    ) {
        self.inventoryAPI = inventoryAPI
        self.dashboardAPI = dashboardAPI
        self.isDemo = isDemo
        self.openSettings = openSettings
        _model = State(initialValue: DashboardModel(api: dashboardAPI))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header.padding(.bottom, 8)
                    tile(.statistics, value: metric(model.widgets.value?.outgoing?.sent), detail: statisticsSubtitle)
                    tile(.inventory, value: metric(model.inventory.value?.kinds), detail: inventorySubtitle)

                    if typeSize.isAccessibilitySize {
                        battleTile
                        towerTile
                    } else {
                        HStack(spacing: 12) {
                            battleTile
                            towerTile
                        }
                    }

                    tile(.sessions, value: metric(model.activeSessionCount), detail: sessionsSubtitle)
                }
                .frame(maxWidth: 620)
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity)
            }
            .background(DashboardPalette.background.ignoresSafeArea())
            .refreshable { await model.refresh() }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: DashboardRoute.self) { route in
                switch route {
                case .statistics:
                    StatisticsView(widgets: model.widgets, reload: model.reloadWidgets)
                case .inventory:
                    InventoryView(api: inventoryAPI)
                case .battle:
                    BattleOverview(widgets: model.widgets, reload: model.reloadWidgets)
                case .tower:
                    TowerOverview(widgets: model.widgets, api: dashboardAPI, reload: model.reloadWidgets)
                case .sessions:
                    SessionsView(sessions: model.sessions, reload: model.reloadSessions)
                }
            }
        }
        .task { await model.refresh() }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("AutoTrade")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                Label(isDemo ? "Демоданные" : "Данные сервера",
                      systemImage: isDemo ? "sparkles" : "externaldrive.connected.to.line.below")
                    .font(.subheadline)
                    .foregroundStyle(DashboardPalette.mint)
            }

            Spacer(minLength: 8)

            Button(action: openSettings) {
                Image(systemName: "gearshape")
                    .font(.system(size: 20, weight: .medium))
                    .frame(width: 46, height: 46)
                    .background(DashboardPalette.surface, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Подключение")
            .accessibilityIdentifier("dashboard.settings")
        }
    }

    private var battleTile: some View {
        tile(.battle, value: metric(model.widgets.value?.battle?.rating),
             detail: widgetsStatus(error: model.widgets.value?.battle?.error) ?? "ММР сезона", square: true)
    }

    private var towerTile: some View {
        tile(.tower, value: metric(model.widgets.value?.tower?.season?.floors),
             detail: widgetsStatus(error: model.widgets.value?.tower?.error) ?? "Этажей за сезон", square: true)
    }

    private var statisticsSubtitle: String {
        if let status = widgetsStatus(error: model.widgets.value?.outgoing?.error) { return status }
        let accepted = metric(model.widgets.value?.outgoing?.acceptedToday)
        return "Отправлено сегодня · принято \(accepted)"
    }

    private var inventorySubtitle: String {
        if model.inventory.isLoading && model.inventory.value == nil { return "Загрузка…" }
        if model.inventory.error != nil && model.inventory.value == nil { return "Сводка недоступна" }
        return "Видов карт · копий \(metric(model.inventory.value?.copies))"
    }

    private var sessionsSubtitle: String {
        if model.sessions.isLoading {
            return model.sessions.value == nil ? "Загрузка…" : "Активных сессий · обновляем…"
        }
        if model.sessions.error != nil && model.sessions.value == nil { return "Сессии недоступны" }
        return "Активных сессий"
    }

    private var sessionsRefreshFailure: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let lastUpdatedAt = model.sessions.lastUpdatedAt {
                Text("Не удалось обновить")
                    .font(.subheadline)
                Text("Данные на \(lastUpdatedAt, format: .dateTime.day().month(.abbreviated).hour().minute())")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Button("Повторить") {
                Task { await model.reloadSessions() }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("dashboard.sessions.retry")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private func widgetsStatus(error: String?) -> String? {
        if model.widgets.isLoading && model.widgets.value == nil { return "Загрузка…" }
        if error != nil || (model.widgets.error != nil && model.widgets.value == nil) { return "Сводка недоступна" }
        return nil
    }

    private func tile(_ route: DashboardRoute, value: String, detail: String, square: Bool = false) -> some View {
        VStack(spacing: 0) {
            NavigationLink(value: route) {
                DashboardTile(route: route, value: value, detail: detail, square: square && !typeSize.isAccessibilitySize)
            }
            .buttonStyle(DashboardTileButtonStyle())
            .accessibilityIdentifier("dashboard.\(route.rawValue)")

            if route == .sessions, model.sessions.error != nil {
                sessionsRefreshFailure
            }
        }
        .background(DashboardPalette.surface.gradient, in: DashboardPalette.tileShape)
        .overlay {
            DashboardPalette.tileShape.strokeBorder(route.tint.opacity(0.24), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}

private enum DashboardRoute: String, Hashable {
    case statistics, inventory, battle, tower, sessions

    var title: String {
        switch self {
        case .statistics: "Статистика"
        case .inventory: "Инвентарь"
        case .battle: "Бои"
        case .tower: "Башня"
        case .sessions: "Сессии"
        }
    }

    var icon: String {
        switch self {
        case .statistics: "chart.bar.xaxis"
        case .inventory: "rectangle.stack.fill"
        case .battle: "bolt.shield.fill"
        case .tower: "building.columns.fill"
        case .sessions: "clock.arrow.circlepath"
        }
    }

    var tint: Color {
        switch self {
        case .statistics: DashboardPalette.mint
        case .inventory: Color(red: 0.63, green: 0.75, blue: 1)
        case .battle: Color(red: 1, green: 0.75, blue: 0.49)
        case .tower: Color(red: 0.79, green: 0.67, blue: 1)
        case .sessions: Color(red: 0.53, green: 0.85, blue: 0.94)
        }
    }
}

private enum DashboardPalette {
    static let background = Color(red: 0.047, green: 0.063, blue: 0.098)
    static let surface = Color(red: 0.09, green: 0.12, blue: 0.18)
    static let mint = Color(red: 0.52, green: 0.92, blue: 0.78)
    static let tileShape = RoundedRectangle(cornerRadius: 21)
}

private struct DashboardTile: View {
    let route: DashboardRoute
    let value: String
    let detail: String
    let square: Bool

    var body: some View {
        Group {
            if square {
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay { stackedContent }
            } else {
                horizontalContent
                    .frame(minHeight: 116)
            }
        }
        .contentShape(DashboardPalette.tileShape)
        .accessibilityElement(children: .combine)
    }

    private var horizontalContent: some View {
        HStack(spacing: 14) {
            icon
            VStack(alignment: .leading, spacing: 4) {
                title
                number
                subtitle
            }
            Spacer(minLength: 0)
            chevron
        }
        .padding(16)
    }

    private var stackedContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
                icon
                Spacer(minLength: 0)
                chevron
            }
            Spacer(minLength: 3)
            title
            number
            subtitle.lineLimit(2)
        }
        .padding(14)
    }

    private var title: some View { Text(route.title).font(.headline) }

    private var number: some View {
        Text(value)
            .font(.system(.title2, design: .monospaced, weight: .semibold))
            .foregroundStyle(route.tint)
    }

    private var subtitle: some View {
        Text(detail).font(.footnote).foregroundStyle(.secondary)
    }

    private var icon: some View {
        Image(systemName: route.icon)
            .font(.system(size: 19, weight: .semibold))
            .frame(width: 44, height: 44)
            .foregroundStyle(route.tint)
            .background(route.tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
            .accessibilityHidden(true)
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }
}

private struct DashboardTileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

#Preview {
    DashboardView(inventoryAPI: DemoAPI(), dashboardAPI: DemoAPI(), isDemo: true, openSettings: {})
        .preferredColorScheme(.dark)
}
