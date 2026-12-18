import Foundation

struct SessionSummary: Decodable, Identifiable, Sendable {
    let id: Int
    let status: String
    let sentTotal: Int
    let accepted: Int
    let pending: Int?

    var statusLabel: String {
        switch status {
        case "active": "Активна"
        case "created": "Создана"
        case "paused": "На паузе"
        case "finished": "Завершена"
        case "cancelled": "Отменена"
        default: status
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, status, accepted, pending
        case sentTotal = "sent_total"
    }
}
