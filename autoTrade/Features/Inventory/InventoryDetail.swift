import SwiftUI

struct InventoryDetail: View {
    let card: InventoryCard

    var body: some View {
        List {
            Section {
                HStack(alignment: .top, spacing: 14) {
                    RankBadge(rank: card.rank)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(card.name).font(.title2.bold())
                        if let manga = card.manga, !manga.isEmpty {
                            Text(manga).foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 8)
            }

            Section("Копии") {
                LabeledContent("Всего", value: metric(card.copies))
                LabeledContent("Свободно", value: metric(card.free))
                LabeledContent("Заблокировано", value: metric(card.locked))
                LabeledContent("В обмене", value: metric(card.inTrade))
                LabeledContent("Для перепродажи", value: metric(card.forResale))
            }

            Section("Карточка") {
                LabeledContent("ID", value: String(card.id))
                if card.isRestricted {
                    Label("С ограничениями", systemImage: "lock.shield").foregroundStyle(.orange)
                }
            }
        }
        .navigationTitle("Карточка")
        .navigationBarTitleDisplayMode(.inline)
    }
}
