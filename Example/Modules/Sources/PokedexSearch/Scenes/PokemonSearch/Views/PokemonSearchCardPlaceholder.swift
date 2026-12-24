import SwiftUI
import UI

struct PokemonSearchCardPlaceholder: View {
    var body: some View {
        Card(inset: 14, cornerRadius: 26) {
            VStack(alignment: .leading, spacing: 6) {
                ShimmerLine(width: 48, font: .caption)
                ShimmerPlaceholder().aspectRatio(1.15, contentMode: .fit).frame(maxHeight: 160)
                ShimmerLine(width: 112, font: .title3)
                ShimmerLine(width: 72, font: .caption)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
