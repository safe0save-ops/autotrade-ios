struct TowerRun: Decodable, Identifiable, Sendable {
    let id: Int
    let status: String
    let floorBefore: Int?
    let floorAfter: Int?
    let durationMin: Int?
    let crystals: Int?
    let startedAt: String?

    var statusLabel: String {
        switch status {
        case "running": "В процессе"
        case "claimed": "Завершён"
        case "claimed_elsewhere": "Награда забрана"
        case "cancelled": "Отменён"
        default: status
        }
    }
}

extension TowerRun {
    enum CodingKeys: String, CodingKey {
        case id, status, crystals
        case floorBefore = "floor_before"
        case floorAfter = "floor_after"
        case durationMin = "duration_min"
        case startedAt = "started_at"
    }
}
