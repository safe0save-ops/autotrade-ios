import Foundation

protocol InventoryServing: Sendable {
    func page(for query: InventoryQuery, offset: Int) async throws -> InventoryPage
}

struct InventoryQuery: Equatable, Sendable {
    let search: String
    let rank: String?

    init(search: String = "", rank: String? = nil) {
        self.search = search.trimmingCharacters(in: .whitespacesAndNewlines)
        self.rank = rank?.uppercased()
    }

    var hasFilters: Bool { !search.isEmpty || rank != nil }
}

struct HTTPInventoryAPI: InventoryServing {
    let client: AutoTradeHTTPClient

    func page(for query: InventoryQuery, offset: Int) async throws -> InventoryPage {
        var parameters = [
            URLQueryItem(name: "view", value: "cards"),
            URLQueryItem(name: "sort", value: "copies"),
            URLQueryItem(name: "dir", value: "desc"),
            URLQueryItem(name: "offset", value: String(offset)),
            URLQueryItem(name: "limit", value: "30")
        ]
        if !query.search.isEmpty { parameters.append(.init(name: "q", value: query.search)) }
        if let rank = query.rank { parameters.append(.init(name: "ranks", value: rank)) }
        return try await client.get("inventory/list", query: parameters)
    }
}
