import Foundation

/// Сервер может вернуть HTTP 200 и ошибку одного виджета.
struct Widgets: Decodable, Sendable {
    struct Battle: Decodable, Sendable {
        struct Window: Decodable, Sendable {
            let mmr: Int?
            let fights: Int?
            let wins: Int?
        }

        let rating: Int?
        let current: Window?
        let previous: Window?
        let nextRefillInMin: Int?
        var error: String? = nil
    }

    struct Tower: Decodable, Sendable {
        struct Season: Decodable, Sendable {
            let floors: Int?
            let rank: Int?
        }

        let season: Season?
        let floor: Int?
        var error: String? = nil
    }

    struct Outgoing: Decodable, Sendable {
        struct RankBalance: Decodable, Identifiable, Sendable {
            var id: String { rank }
            let rank: String
            let net: Int
            let got: Int
            let gave: Int
        }

        let sent: Int?
        let acceptedToday: Int?
        let pending: Int?
        let net: Int?
        let byRank: [RankBalance]?
        var error: String? = nil
    }

    let battle: Battle?
    let tower: Tower?
    let outgoing: Outgoing?
}
