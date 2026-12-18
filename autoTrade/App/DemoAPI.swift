import Foundation

struct DemoAPI: InventoryServing, DashboardServing {
    private static let cards: [InventoryCard] = {
        let groups: [(name: String, series: String, rank: String, count: Int)] = [
            ("Северное сияние", "Полярный архив", "A", 8),
            ("Звёздный атлас", "Полярный архив", "S", 7),
            ("Звёздный атлас", "Полярный архив", "A", 6),
            ("Лунная станция", "Орбита", "L", 5),
            ("Зеркальный город", "Хроники тумана", "B", 4),
            ("Последний маяк", "Хроники тумана", "E", 4),
            ("Медный компас", "Дороги ветра", "C", 4),
            ("Дикий шафран", "Дороги ветра", "D", 4)
        ]

        return groups.enumerated().flatMap { groupIndex, group in
            (0..<group.count).map { index in
                let copies = 42 - groupIndex * 3 - index
                return InventoryCard(
                    id: 101 + groupIndex * 10 + index,
                    rawName: index == 0 ? group.name : "\(group.name) · \(index + 1)",
                    rawRank: group.rank, manga: group.series, copies: copies,
                    free: copies - 3, locked: 1, inTrade: 1, forResale: 1,
                    banned: groupIndex == 2 && index == 0 ? 1 : 0
                )
            }
        }
        .sorted { ($0.copies, -$0.id) > ($1.copies, -$1.id) }
    }()

    func page(for query: InventoryQuery, offset: Int) async throws -> InventoryPage {
        let cards = Self.cards.filter { card in
            (query.rank == nil || query.rank == card.rank) &&
            (query.search.isEmpty || card.name.localizedCaseInsensitiveContains(query.search) ||
             card.manga?.localizedCaseInsensitiveContains(query.search) == true)
        }
        return InventoryPage(total: cards.count, offset: offset, items: Array(cards.dropFirst(offset).prefix(12)))
    }

    func widgets() async throws -> Widgets {
        Widgets(
            battle: .init(rating: 1240, current: .init(mmr: 18, fights: 7, wins: 5),
                          previous: .init(mmr: -6, fights: 8, wins: 3), nextRefillInMin: 42),
            tower: .init(season: .init(floors: 18, rank: 27), floor: 41),
            outgoing: .init(sent: 23, acceptedToday: 8, pending: 4, net: 5, byRank: [
                .init(rank: "S", net: 3, got: 5, gave: 2),
                .init(rank: "A", net: 4, got: 5, gave: 1),
                .init(rank: "B", net: -2, got: 1, gave: 3)
            ])
        )
    }

    func inventorySummary() async throws -> InventorySummary {
        InventorySummary(kinds: Self.cards.count, copies: Self.cards.reduce(0) { $0 + $1.copies })
    }

    func sessions() async throws -> [SessionSummary] {
        [
            .init(id: 9, status: "active", sentTotal: 12, accepted: 4, pending: 4),
            .init(id: 8, status: "finished", sentTotal: 11, accepted: 4, pending: 0),
            .init(id: 7, status: "finished", sentTotal: 17, accepted: 6, pending: 0)
        ]
    }

    func towerRuns() async throws -> [TowerRun] {
        [
            .init(id: 18, status: "running", floorBefore: 41, floorAfter: nil, durationMin: 60,
                  crystals: nil, startedAt: "2026-12-15T11:30:00.000Z"),
            .init(id: 17, status: "claimed", floorBefore: 39, floorAfter: 41, durationMin: 60,
                  crystals: 630, startedAt: "2026-12-15T10:20:00.000Z")
        ]
    }
}
