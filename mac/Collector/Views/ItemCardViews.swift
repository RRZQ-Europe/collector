import AppKit
import SwiftUI

struct ItemGridCard: View {
    let content: ItemCardBuilder.Content
    let photoData: Data?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if content.showsPhoto {
                photo
            }
            Text(content.name)
                .font(.headline.weight(.bold))
                .foregroundStyle(WoodPalette.ink)
                .lineLimit(2, reservesSpace: true)
                .multilineTextAlignment(.leading)
            ForEach(0..<2, id: \.self) { index in
                Text(index < content.lines.count ? content.lines[index] : " ")
                    .font(.subheadline)
                    .foregroundStyle(WoodPalette.inkSecondary)
                    .lineLimit(1)
                    .opacity(index < content.lines.count ? 1 : 0)
                    .accessibilityHidden(index >= content.lines.count)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .woodPlaque()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
    }

    @ViewBuilder
    private var photo: some View {
        Group {
            if let image = Self.image(from: photoData) {
                Self.filledPhoto(image)
            } else {
                Color(red: 0.94, green: 0.90, blue: 0.84)
            }
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .aspectRatio(4.0 / 3.0, contentMode: .fit)
        .clipped()
        .overlay {
            Rectangle()
                .strokeBorder(WoodPalette.insetLine, lineWidth: 1)
        }
    }

    private var spokenLabel: String {
        ([content.name] + content.lines).joined(separator: ", ")
    }

    private static func image(from data: Data?) -> NSImage? {
        CollectorImage.nsImage(from: data)
    }

    private static func filledPhoto(_ image: NSImage) -> some View {
        Image(nsImage: image)
            .resizable()
            .scaledToFill()
    }
}

struct ItemListRow: View {
    let content: ItemCardBuilder.Content
    let photoData: Data?

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            if content.showsPhoto, let image = Self.image(from: photoData) {
                WoodFramedPhoto(image: image)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(content.name)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(WoodPalette.ink)
                    .lineLimit(1)
                ForEach(Array(content.lines.prefix(2).enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(WoodPalette.inkSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .woodPlaque()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
    }

    private var spokenLabel: String {
        ([content.name] + content.lines).joined(separator: ", ")
    }

    private static func image(from data: Data?) -> NSImage? {
        CollectorImage.nsImage(from: data)
    }
}

private enum WoodPalette {
    static let ink = Color(red: 0.16, green: 0.10, blue: 0.05)
    static let inkSecondary = Color(red: 0.34, green: 0.24, blue: 0.14)
    static let insetLine = Color(red: 0.22, green: 0.14, blue: 0.07).opacity(0.55)
    static let rim = Color(red: 0.28, green: 0.17, blue: 0.07)
}

private struct WoodFill: View {
    var body: some View {
        Image("WoodTexture")
            .resizable()
            .scaledToFill()
    }
}

private struct WoodPlaqueModifier: ViewModifier {
    var cornerRadius: CGFloat = 8

    func body(content: Content) -> some View {
        content
            .background { WoodFill() }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(WoodPalette.rim.opacity(0.9), lineWidth: 1.5)
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.28), Color.black.opacity(0.18)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            }
            .overlay { WoodScrews(size: 7, inset: 4) }
            .shadow(color: .black.opacity(0.14), radius: 2, y: 1)
    }
}

private extension View {
    func woodPlaque(cornerRadius: CGFloat = 8) -> some View {
        modifier(WoodPlaqueModifier(cornerRadius: cornerRadius))
    }
}

/// Square photo set into its own small wooden frame, used on list rows.
private struct WoodFramedPhoto: View {
    let image: NSImage

    var body: some View {
        Image(nsImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: 52, height: 52)
            .clipped()
            .overlay {
                Rectangle().strokeBorder(WoodPalette.insetLine, lineWidth: 1)
            }
            .padding(5)
            .background { WoodFill() }
            .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(WoodPalette.rim.opacity(0.85), lineWidth: 1)
            }
            .overlay { WoodScrews(size: 4.5, inset: 1) }
    }
}

private struct WoodScrews: View {
    var size: CGFloat
    var inset: CGFloat

    var body: some View {
        ZStack {
            screw.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            screw.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            screw.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            screw.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .padding(inset)
        .accessibilityHidden(true)
    }

    private var screw: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(white: 0.86),
                            Color(white: 0.48),
                            Color(white: 0.28)
                        ],
                        center: UnitPoint(x: 0.35, y: 0.32),
                        startRadius: 0,
                        endRadius: size * 0.7
                    )
                )
            Capsule()
                .fill(Color.black.opacity(0.6))
                .frame(width: size * 0.55, height: max(0.6, size * 0.12))
            Circle()
                .strokeBorder(Color.black.opacity(0.4), lineWidth: 0.4)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.35), radius: 0.4, y: 0.4)
    }
}
