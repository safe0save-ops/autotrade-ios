import Foundation

protocol DashboardServing: Sendable {
    func widgets() async throws -> Widgets
    func inventorySummary() async throws -> InventorySummary
    func sessions() async throws -> [SessionSummary]
    func towerRuns() async throws -> [TowerRun]
}

struct HTTPDashboardAPI: DashboardServing {
    let client: AutoTradeHTTPClient

    func widgets() async throws -> Widgets {
        try await client.get("dashboard/widgets")
    }

    func inventorySummary() async throws -> InventorySummary {
        try await client.get("inventory/summary")
    }

    func sessions() async throws -> [SessionSummary] {
        try await client.get("outgoing/sessions")
    }

    func towerRuns() async throws -> [TowerRun] {
        let response: TowerRunsResponse = try await client.get("tower/runs", query: [.init(name: "limit", value: "20")])
        return response.runs
    }
}

private struct TowerRunsResponse: Decodable, Sendable {
    let runs: [TowerRun]
}
