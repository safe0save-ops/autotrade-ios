import Foundation
import Observation

/// При сбое оставляем данные, которые уже загрузили.
@MainActor
@Observable
final class Loadable<Value: Sendable> {
    private(set) var value: Value?
    private(set) var lastUpdatedAt: Date?
    private(set) var isLoading = false
    private(set) var error: String?

    func load(_ operation: @Sendable () async throws -> Value) async {
        guard !isLoading, !Task.isCancelled else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            let result = try await operation()
            guard !Task.isCancelled else { return }
            value = result
            lastUpdatedAt = .now
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else { return }
            self.error = AutoTradeAPIError.message(for: error)
        }
    }
}
