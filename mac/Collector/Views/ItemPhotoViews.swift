import SwiftUI

struct ItemPhotoCarousel: View {
    let photos: [DraftPhoto]
    @Binding var page: Int
    var onTap: () -> Void

    var body: some View {
        if !photos.isEmpty {
            VStack(spacing: 8) {
                ZStack {
                    photoImage(photos[safePage].previewData)
                        .onTapGesture(perform: onTap)
                        .accessibilityLabel("Photo \(safePage + 1) of \(photos.count)")
                        .accessibilityHint("Opens the photo full screen")

                    if photos.count > 1 {
                        HStack {
                            carouselButton("chevron.left", enabled: safePage > 0) {
                                page = max(0, safePage - 1)
                            }
                            Spacer()
                            carouselButton("chevron.right", enabled: safePage < photos.count - 1) {
                                page = min(photos.count - 1, safePage + 1)
                            }
                        }
                        .padding(.horizontal, 8)
                    }
                }
                .frame(height: 280)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                if photos.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(photos.indices, id: \.self) { index in
                            Circle()
                                .fill(index == safePage ? Color.primary : Color.secondary.opacity(0.4))
                                .frame(width: 7, height: 7)
                                .onTapGesture { page = index }
                        }
                    }
                    .accessibilityHidden(true)
                }
            }
        }
    }

    private var safePage: Int {
        min(max(page, 0), max(photos.count - 1, 0))
    }

    private func carouselButton(_ systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.title3.weight(.semibold))
                .padding(8)
                .background(.ultraThinMaterial, in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }

    @ViewBuilder
    private func photoImage(_ data: Data) -> some View {
        if let image = CollectorImage.nsImage(from: data) {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
        }
    }
}

/// Full-window pages. Each photo can be zoomed with the trackpad or a double click.
struct ItemPhotoZoomScreen: View {
    let photos: [DraftPhoto]
    @State var page: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if photos.indices.contains(page) {
                ZoomablePhoto(data: photos[page].imageData)
                    .accessibilityLabel("Photo \(page + 1) of \(photos.count)")
            }
            HStack {
                if photos.count > 1 {
                    Button {
                        page = max(0, page - 1)
                    } label: {
                        Image(systemName: "chevron.left.circle.fill")
                            .font(.title)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .black.opacity(0.45))
                    }
                    .disabled(page == 0)
                    .padding()
                    Spacer()
                    Button {
                        page = min(photos.count - 1, page + 1)
                    } label: {
                        Image(systemName: "chevron.right.circle.fill")
                            .font(.title)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .black.opacity(0.45))
                    }
                    .disabled(page >= photos.count - 1)
                    .padding()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.45))
                    .padding()
            }
            .accessibilityLabel("Close")
            .keyboardShortcut(.cancelAction)
        }
        .frame(minWidth: 720, minHeight: 520)
    }
}

struct ZoomablePhoto: View {
    let data: Data
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        GeometryReader { proxy in
            if let image = CollectorImage.nsImage(from: data) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .scaleEffect(scale)
                    .offset(offset)
                    .gesture(magnify)
                    .simultaneousGesture(drag)
                    .onTapGesture(count: 2, perform: toggleZoom)
            }
        }
    }

    private var magnify: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                scale = min(5, max(1, lastScale * value))
            }
            .onEnded { _ in
                lastScale = scale
                if scale <= 1.01 {
                    resetZoom()
                }
            }
    }

    private var drag: some Gesture {
        DragGesture()
            .onChanged { value in
                guard scale > 1 else { return }
                offset = CGSize(
                    width: lastOffset.width + value.translation.width,
                    height: lastOffset.height + value.translation.height
                )
            }
            .onEnded { _ in
                lastOffset = offset
            }
    }

    private func toggleZoom() {
        withAnimation(.snappy) {
            if scale > 1 {
                resetZoom()
            } else {
                scale = 2.5
                lastScale = 2.5
            }
        }
    }

    private func resetZoom() {
        scale = 1
        lastScale = 1
        offset = .zero
        lastOffset = .zero
    }
}
