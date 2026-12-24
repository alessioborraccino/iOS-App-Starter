#if DEBUG
    import SwiftUI

    private struct DesignSystemPreviewView: View {
        @State private var isExpanded = true
        let palette = ColorPalette()
        let scale = Typography.Scale()

        private static let artwork = ImageRenderer(
            content: Text("📚").font(.system(size: 48))
        )
        .uiImage.map { Image(uiImage: $0) }

        private var colors: [(String, Color)] {
            [
                ("Accent", palette.accent), ("Secondary accent", palette.secondaryAccent),
                ("Background", palette.background), ("Surface", palette.surface),
                ("Primary text", palette.primaryText), ("Secondary text", palette.secondaryText),
                ("Tertiary text", palette.tertiaryText), ("Border", palette.border),
                ("Separator", palette.separator), ("Success", palette.success),
                ("Warning", palette.warning), ("Error", palette.error), ("Disabled", palette.disabled),
            ]
        }

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.large) {
                    Text("Components").font(scale[.title])
                    CollapsibleCard(
                        isExpanded: $isExpanded,
                        tint: .indigo,
                        accessibilityValue: Text(isExpanded ? "Expanded" : "Collapsed")
                    ) {
                        Label("Reading list", systemImage: "books.vertical")
                        Spacer()
                    } content: {
                        Card {
                            VStack(alignment: .leading, spacing: Spacing.small) {
                                Pill(Text("Fiction"), systemImage: "book", tint: .indigo, isSelected: true)
                                if let artwork = Self.artwork {
                                    Pill(Text("Illustrated"), image: artwork)
                                }
                                Pill(Text("New arrivals"))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    ShimmerPlaceholder().frame(width: 86, height: 86)
                    Text("Colors").font(scale[.title])
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110))]) {
                        ForEach(colors, id: \.0) { name, color in
                            VStack {
                                RoundedRectangle(cornerRadius: CornerRadius.medium)
                                    .fill(color)
                                    .frame(height: 44)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: CornerRadius.medium)
                                            .strokeBorder(palette.border)
                                    }
                                Text(name).font(.caption)
                            }
                        }
                    }
                    Text("Typography").font(scale[.title])
                    ForEach(Typography.allCases, id: \.self) { style in
                        Text(String(describing: style)).font(scale[style])
                    }
                    Text("Spacing").font(scale[.title])
                    ForEach(
                        [
                            Spacing.extraSmall, Spacing.small, Spacing.medium, Spacing.large,
                            Spacing.extraLarge, Spacing.huge,
                        ],
                        id: \.self
                    ) { spacing in
                        HStack {
                            Rectangle().fill(palette.accent).frame(width: spacing, height: Spacing.medium)
                            Text("\(Int(spacing)) pt")
                        }
                    }
                    Text("Corner radii").font(scale[.title])
                    HStack {
                        ForEach([CornerRadius.small, CornerRadius.medium, CornerRadius.large], id: \.self) { radius in
                            RoundedRectangle(cornerRadius: radius)
                                .fill(palette.secondaryAccent)
                                .frame(height: 48)
                        }
                    }
                }
                .padding(Spacing.medium)
            }
            .foregroundStyle(palette.primaryText)
            .background(palette.background)
        }
    }

    #Preview("Light") {
        DesignSystemPreviewView().preferredColorScheme(.light)
    }

    #Preview("Dark") {
        DesignSystemPreviewView().preferredColorScheme(.dark)
    }

    #Preview("Accessibility type") {
        DesignSystemPreviewView().dynamicTypeSize(.accessibility3)
    }
#endif
