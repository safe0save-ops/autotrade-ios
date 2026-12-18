import Foundation

struct InventorySummary: Decodable, Sendable {
    let kinds: Int
    let copies: Int
}
