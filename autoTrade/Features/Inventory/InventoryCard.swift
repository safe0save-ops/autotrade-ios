import Foundation

struct InventoryCard: Identifiable, Hashable, Decodable, Sendable {
    let id: Int
    let rawName: String?
    let rawRank: String?
    let manga: String?
    let copies: Int
    let free: Int?
    let locked: Int?
    let inTrade: Int?
    let forResale: Int?
    let banned: Int?

    var name: String {
        guard let rawName, !rawName.isEmpty else { return "Без названия" }
        return rawName
    }

    var rank: String {
        guard let rawRank, !rawRank.isEmpty else { return "—" }
        return rawRank
    }

    var isRestricted: Bool { banned.map { $0 != 0 } ?? false }

    enum CodingKeys: String, CodingKey {
        // У всех копий одной карты один и тот же card_id.
        case id = "card_id"
        case rawName = "name"
        case rawRank = "rank"
        case manga, copies, free, locked, banned
        case inTrade = "in_trade"
        case forResale = "for_resale"
    }
}
