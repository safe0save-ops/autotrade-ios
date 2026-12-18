import SwiftUI

struct RankPicker: View {
    @Binding var rank: String?
    private let ranks = ["E", "D", "C", "B", "G", "P", "A", "S", "L", "V", "N", "H", "X", "Q", "K", "W"]

    var body: some View {
        Menu {
            Picker("Ранг", selection: $rank) {
                Text("Все ранги").tag(nil as String?)
                ForEach(ranks, id: \.self) { rank in
                    Text(rank).tag(Optional(rank))
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label(rank.map { "Ранг \($0)" } ?? "Все ранги",
                  systemImage: rank == nil ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill")
        }
        .accessibilityIdentifier("inventory.rank")
    }
}
