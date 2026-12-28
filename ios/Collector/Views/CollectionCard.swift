import SwiftUI
import UIKit

/// One collection on the home grid, with a long-press menu and a left swipe.
struct CollectionCard: View {
    let collection: Collection
    @Binding var path: NavigationPath
    var isRevealed: Bool
    var onReveal: (Bool) -> Void
    var onRename: () -> Void
    var onChangeIcon: () -> Void
    var onDelete: () -> Void

    @State private var offset: CGFloat = 0

    private let revealWidth: CGFloat = 132

    var body: some View {
        NavigationLink(value: CollectionRoute(collectionID: collection.id)) {
            cardFace
        }
        .buttonStyle(.plain)
        .offset(x: offset)
        .background(alignment: .trailing) {
            if isRevealed || offset != 0 {
                actionColumn
                    .frame(width: revealWidth)
            }
        }
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .simultaneousGesture(swipeGesture)
        .overlay {
            if isRevealed {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { close() }
            }
        }
        .accessibilityElement(children: .contain)
        .onChange(of: isRevealed) { _, revealed in
            withAnimation(.snappy) {
                offset = revealed ? -revealWidth : 0
            }
        }
    }

    private var cardFace: some View {
        let count = collection.activeItems.count
        let countLabel = String(localized: "\(count) items")
        return VStack(alignment: .center, spacing: 8) {
            CrateCover(imageData: collection.previewImageData)

            VStack(alignment: .center, spacing: 2) {
                Text(collection.name)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(Self.nameColor)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                Text(countLabel)
                    .font(.subheadline)
                    .foregroundStyle(Self.countColor)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(collection.name), \(countLabel)")
        .accessibilityHint("Opens the collection")
        .contextMenu {
            Button("Rename", systemImage: "pencil", action: onRename)
            Button("Change icon", systemImage: "photo", action: onChangeIcon)
            Divider()
            Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
        }
    }

    /// Fixed ink so the labels stay readable on the cream paper in dark mode.
    private static let nameColor = Color(red: 0.16, green: 0.12, blue: 0.08)
    private static let countColor = Color(red: 0.38, green: 0.34, blue: 0.30)

    private var actionColumn: some View {
        VStack(spacing: 8) {
            swipeButton("Rename", systemImage: "pencil", action: onRename)
            swipeButton("Change icon", systemImage: "photo", action: onChangeIcon)
            swipeButton("Delete", systemImage: "trash", role: .destructive, action: onDelete)
        }
        .padding(.horizontal, 6)
        .frame(maxHeight: .infinity)
    }

    private func swipeButton(
        _ title: String,
        systemImage: String,
        role: ButtonRole? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(role: role) {
            close()
            action()
        } label: {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                Text(title)
                    .font(.caption2)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .tint(role == .destructive ? .red : .accentColor)
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 24, coordinateSpace: .local)
            .onChanged { value in
                let travel = value.translation
                guard abs(travel.width) > abs(travel.height) else { return }
                let base: CGFloat = isRevealed ? -revealWidth : 0
                offset = min(0, max(-revealWidth - 12, base + travel.width))
            }
            .onEnded { value in
                let travel = value.translation
                guard abs(travel.width) > abs(travel.height) else {
                    withAnimation(.snappy) { offset = isRevealed ? -revealWidth : 0 }
                    return
                }
                if travel.width < -48 {
                    onReveal(true)
                } else if travel.width > 36 {
                    onReveal(false)
                } else {
                    withAnimation(.snappy) { offset = isRevealed ? -revealWidth : 0 }
                }
            }
    }

    private func close() {
        onReveal(false)
    }
}

/// Wooden crate with the collection cover sitting in the transparent window.
private struct CrateCover: View {
    let imageData: Data?

    @Environment(\.displayScale) private var displayScale

    /// Transparent photo window in the frame artwork, as fractions of the 3:4 image.
    private static let window = CGRect(x: 0.2083, y: 0.1357, width: 0.5833, height: 0.4619)
    /// Outer edge of the white border around that window.
    private static let whiteFrame = CGRect(x: 0.1784, y: 0.1113, width: 0.6445, height: 0.5068)

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let window = CGRect(
                x: size.width * Self.window.origin.x,
                y: size.height * Self.window.origin.y,
                width: size.width * Self.window.width,
                height: size.height * Self.window.height
            )
            let borderWidth = 1 / displayScale
            let white = CGRect(
                x: size.width * Self.whiteFrame.origin.x - borderWidth,
                y: size.height * Self.whiteFrame.origin.y - borderWidth,
                width: size.width * Self.whiteFrame.width + borderWidth * 2,
                height: size.height * Self.whiteFrame.height + borderWidth * 2
            )
            ZStack {
                Color.black
                    .frame(width: white.width, height: white.height)
                    .position(x: white.midX, y: white.midY)
                    .accessibilityHidden(true)
                cover
                    .frame(width: window.width, height: window.height)
                    .clipped()
                    .position(x: window.midX, y: window.midY)
                Image("CrateFrame")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size.width, height: size.height)
                    .shadow(color: .black.opacity(0.2), radius: 8, y: 5)
                    .accessibilityHidden(true)
            }
        }
        .aspectRatio(3.0 / 4.0, contentMode: .fit)
    }

    @ViewBuilder
    private var cover: some View {
        if let imageData, let image = UIImage(data: imageData) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                Color(red: 0.94, green: 0.90, blue: 0.84)
                Image(systemName: "photo")
                    .font(.title2)
                    .foregroundStyle(Color(red: 0.55, green: 0.48, blue: 0.40))
            }
            .accessibilityHidden(true)
        }
    }
}
