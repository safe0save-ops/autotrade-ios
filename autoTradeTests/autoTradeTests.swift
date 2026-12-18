import Foundation
import XCTest
@testable import autoTrade

final class autoTradeTests: XCTestCase {
    func testDecodesInventoryPage() throws {
        let json = """
        {
            "total": 2,
            "offset": 0,
            "items": [
                {"card_id": 101, "name": "Атлас", "rank": "A", "copies": 2},
                {"card_id": 102, "name": null, "rank": null, "copies": 3,
                 "free": 1, "locked": 1, "in_trade": 1, "for_resale": 0, "banned": 1}
            ]
        }
        """

        let page = try JSONDecoder().decode(InventoryPage.self, from: Data(json.utf8))

        XCTAssertEqual(page.total, 2)
        XCTAssertEqual(page.items.map(\.id), [101, 102])
        XCTAssertEqual(page.items.first?.copies, 2)
        XCTAssertEqual(page.items.last?.name, "Без названия")
        XCTAssertEqual(page.items.last?.rank, "—")
        XCTAssertEqual(page.items.last?.inTrade, 1)
        XCTAssertEqual(page.items.last?.isRestricted, true)
    }

    @MainActor
    func testFetchInventoryPageIncludesFiltersAndOffset() async throws {
        let baseURL = try XCTUnwrap(URL(string: "https://autotrade.example/api"))
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [InventoryURLProtocol.self]
        let client = AutoTradeHTTPClient(baseURL: baseURL, session: URLSession(configuration: configuration))
        let page = try await HTTPInventoryAPI(client: client)
            .page(for: InventoryQuery(search: "  Том & Джерри +  ", rank: "e"), offset: 2)

        XCTAssertEqual(page.offset, 2)
        XCTAssertEqual(page.items.first?.rank, "E")
    }

    @MainActor
    func testPaginationAdvancesByServerRowsAndPreservesCardsOnFailure() async {
        let api = PagingAPI()
        let model = InventoryModel(api: api)

        await model.reload(InventoryQuery())
        XCTAssertEqual(model.cards.map(\.id), [1, 2])

        await model.loadMore()
        XCTAssertEqual(model.cards.map(\.id), [1, 2])
        XCTAssertTrue(model.hasMore)
        XCTAssertNotNil(model.paginationError)

        await model.loadMore()
        XCTAssertEqual(model.cards.map(\.id), [1, 2, 3])
        XCTAssertNil(model.paginationError)

        await model.loadMore()
        XCTAssertEqual(model.cards.map(\.id), [1, 2, 3, 4])
        XCTAssertFalse(model.hasMore)
        let offsets = await api.offsets
        XCTAssertEqual(offsets, [0, 2, 2, 4])
    }

    @MainActor
    func testLatePageCannotChangeNewSearchResults() async {
        let api = SlowPageAPI()
        let model = InventoryModel(api: api)

        await model.reload(InventoryQuery())
        XCTAssertTrue(model.hasMore)
        let pagination = Task { await model.loadMore() }
        await api.waitForPagination()

        await model.reload(InventoryQuery(search: "Новая карта"))
        await api.finishPagination()
        await pagination.value

        XCTAssertEqual(model.cards.map(\.id), [3])
        XCTAssertEqual(model.total, 1)
        XCTAssertFalse(model.hasMore)
        XCTAssertFalse(model.isLoadingMore)
    }

    @MainActor
    func testSessionsFailureLeavesOtherDashboardSectionsAvailable() async {
        let api = FailingSessionsAPI()
        let dashboard = DashboardModel(api: api)

        await dashboard.refresh()
        XCTAssertNotNil(dashboard.sessions.error)
        XCTAssertNil(dashboard.sessions.value)
        XCTAssertEqual(dashboard.widgets.value?.battle?.rating, 1240)
        XCTAssertNotNil(dashboard.inventory.value)

        await dashboard.reloadSessions()
        XCTAssertEqual(dashboard.sessions.value?.count, 0)
        XCTAssertNil(dashboard.sessions.error)
        let calls = await api.summaryCalls
        XCTAssertEqual(calls, 1)
    }

    @MainActor
    func testRetryAfterFailedRefreshOnlyReloadsSessions() async throws {
        let api = FailingSessionsAPI(failureAttempt: 2)
        let dashboard = DashboardModel(api: api)

        await dashboard.refresh()
        XCTAssertEqual(dashboard.activeSessionCount, 1)
        let lastUpdatedAt = try XCTUnwrap(dashboard.sessions.lastUpdatedAt)

        await dashboard.refresh()
        XCTAssertNotNil(dashboard.sessions.error)
        XCTAssertEqual(dashboard.activeSessionCount, 1)
        XCTAssertEqual(dashboard.sessions.lastUpdatedAt, lastUpdatedAt)

        await dashboard.reloadSessions()
        XCTAssertEqual(dashboard.activeSessionCount, 0)
        XCTAssertNil(dashboard.sessions.error)
        let widgetCalls = await api.widgetCalls
        let summaryCalls = await api.summaryCalls
        let sessionCalls = await api.sessionCalls
        XCTAssertEqual(widgetCalls, 2)
        XCTAssertEqual(summaryCalls, 2)
        XCTAssertEqual(sessionCalls, 3)
    }

    func testServerConnectionRejectsEmbeddedCredentialsAndQuery() {
        XCTAssertNil(ServerConnection(address: "https://user:pass@example.com", accessKey: ""))
        XCTAssertNil(ServerConnection(address: "https://example.com?key=secret", accessKey: ""))
        XCTAssertNil(ServerConnection(address: "ftp://example.com", accessKey: ""))
        XCTAssertEqual(ServerConnection(address: " http://127.0.0.1:3099 ", accessKey: " demo ")?.accessKey, "demo")
    }
}

private final class InventoryURLProtocol: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let query = components.percentEncodedQuery,
              components.path == "/api/inventory/list",
              request.value(forHTTPHeaderField: "Accept") == "application/json",
              query.contains("ranks=E"), query.contains("offset=2"), query.contains("view=cards"),
              query.contains("%2B"),
              components.queryItems?.first(where: { $0.name == "q" })?.value == "Том & Джерри +" else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        let json = """
        {"total":3,"offset":2,"items":[{"card_id":1,"name":"Том & Джерри +","rank":"E","copies":1}]}
        """
        guard let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(json.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private actor PagingAPI: InventoryServing {
    private(set) var offsets: [Int] = []

    func page(for query: InventoryQuery, offset: Int) async throws -> InventoryPage {
        offsets.append(offset)
        switch offset {
        case 0:
            return fixturePage(offset: 0, total: 5, ids: [1, 2])
        case 2 where offsets.count == 2:
            throw AutoTradeAPIError.httpStatus(503)
        case 2:
            return fixturePage(offset: 2, total: 5, ids: [2, 3])
        case 4:
            return fixturePage(offset: 4, total: 5, ids: [4])
        default:
            throw AutoTradeAPIError.invalidPage
        }
    }
}

private actor SlowPageAPI: InventoryServing {
    private var response: CheckedContinuation<InventoryPage, Never>?
    private var started: CheckedContinuation<Void, Never>?

    func page(for query: InventoryQuery, offset: Int) async throws -> InventoryPage {
        if query.hasFilters { return fixturePage(offset: 0, total: 1, ids: [3]) }
        if offset == 0 { return fixturePage(offset: 0, total: 2, ids: [1]) }

        return await withCheckedContinuation { continuation in
            response = continuation
            started?.resume()
            started = nil
        }
    }

    func waitForPagination() async {
        if response == nil {
            await withCheckedContinuation { started = $0 }
        }
    }

    func finishPagination() {
        response?.resume(returning: fixturePage(offset: 1, total: 2, ids: [2]))
        response = nil
    }
}

private actor FailingSessionsAPI: DashboardServing {
    private let failureAttempt: Int
    private(set) var sessionCalls = 0
    private(set) var summaryCalls = 0
    private(set) var widgetCalls = 0

    init(failureAttempt: Int = 1) {
        self.failureAttempt = failureAttempt
    }

    func widgets() async throws -> Widgets {
        widgetCalls += 1
        return try await DemoAPI().widgets()
    }

    func inventorySummary() async throws -> InventorySummary {
        summaryCalls += 1
        return try await DemoAPI().inventorySummary()
    }

    func sessions() async throws -> [SessionSummary] {
        sessionCalls += 1
        if sessionCalls == failureAttempt { throw AutoTradeAPIError.httpStatus(503) }
        if sessionCalls < failureAttempt { return try await DemoAPI().sessions() }
        return []
    }

    func towerRuns() async throws -> [TowerRun] { [] }
}

private func fixturePage(offset: Int, total: Int, ids: [Int]) -> InventoryPage {
    let cards = ids.map { id in
        InventoryCard(id: id, rawName: "Карта", rawRank: "E", manga: nil, copies: 1,
                      free: 1, locked: 0, inTrade: 0, forResale: 0, banned: 0)
    }
    return InventoryPage(total: total, offset: offset, items: cards)
}
