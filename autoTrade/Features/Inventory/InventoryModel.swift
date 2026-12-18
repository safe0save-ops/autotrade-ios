import Foundation
import Observation

@MainActor
@Observable
final class InventoryModel {
    private let api: any InventoryServing
    // Если список уже начали обновлять заново, отбрасываем старый ответ.
    private var generation = UUID()
    private var nextOffset: Int?

    private(set) var query: InventoryQuery?
    private(set) var cards: [InventoryCard] = []
    private(set) var total: Int?
    private(set) var isReloading = false
    private(set) var isLoadingMore = false
    private(set) var reloadError: String?
    private(set) var paginationError: String?

    var hasMore: Bool { nextOffset != nil }

    init(api: any InventoryServing) {
        self.api = api
    }

    func reload(_ query: InventoryQuery, debounce: Bool = false) async {
        guard !Task.isCancelled else { return }

        let request = UUID()
        generation = request

        // При обычном обновлении оставляем старый список, пока грузится новый.
        if query != self.query {
            self.query = query
            cards = []
            total = nil
            nextOffset = nil
        }
        isReloading = true
        isLoadingMore = false
        reloadError = nil
        paginationError = nil

        defer {
            if generation == request { isReloading = false }
        }

        do {
            if debounce { try await Task.sleep(for: .milliseconds(300)) }
            let page = try await api.page(for: query, offset: 0)
            try Task.checkCancellation()
            guard generation == request else { return }
            try apply(page, requestedOffset: 0)
        } catch {
            guard generation == request, !Task.isCancelled, !(error is CancellationError) else { return }
            reloadError = AutoTradeAPIError.message(for: error)
        }
    }

    func loadMore() async {
        guard let query, let nextOffset, !isReloading, !isLoadingMore, !Task.isCancelled else { return }

        let request = generation
        isLoadingMore = true
        paginationError = nil

        defer {
            if generation == request { isLoadingMore = false }
        }

        do {
            let page = try await api.page(for: query, offset: nextOffset)
            try Task.checkCancellation()
            guard generation == request else { return }
            try apply(page, requestedOffset: nextOffset)
        } catch {
            guard generation == request, !Task.isCancelled, !(error is CancellationError) else { return }
            paginationError = AutoTradeAPIError.message(for: error)
        }
    }

    private func apply(_ page: InventoryPage, requestedOffset: Int) throws {
        // Считаем смещение по ответу сервера, даже если в списке убрали дубли.
        let (consumed, overflow) = page.offset.addingReportingOverflow(page.items.count)
        guard page.offset == requestedOffset, page.total >= 0, !overflow else {
            throw AutoTradeAPIError.invalidPage
        }

        var existing = requestedOffset == 0 ? [] : cards
        var seen = Set(existing.map(\.id))
        existing.append(contentsOf: page.items.filter { seen.insert($0.id).inserted })
        cards = existing
        total = page.total
        nextOffset = !page.items.isEmpty && consumed < page.total ? consumed : nil
    }
}
