struct InventoryPage: Decodable, Sendable {
    let total: Int
    let offset: Int
    let items: [InventoryCard]
}
