import SwiftUI
import UIKit

struct ItemPhotoCarousel: View {
    let photos: [DraftPhoto]
    @Binding var page: Int
    var onTap: () -> Void

    var body: some View {
        if !photos.isEmpty {
            TabView(selection: $page) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    photoImage(photo.previewData)
                        .onTapGesture(perform: onTap)
                        .tag(index)
                        .accessibilityLabel("Photo \(index + 1) of \(photos.count)")
                        .accessibilityHint("Opens the photo full screen")
                }
            }
            .tabViewStyle(.page(indexDisplayMode: photos.count > 1 ? .always : .never))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .frame(height: 280)
            .background(CarouselPageClearer())
        }
    }

    @ViewBuilder
    private func photoImage(_ data: Data) -> some View {
        if let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
        }
    }
}

/// TabView's page style paints an opaque backing. Clear it so the paper shows through.
private struct CarouselPageClearer: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = ClearPageHost()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        (uiView as? ClearPageHost)?.clearAncestors()
    }
}

private final class ClearPageHost: UIView {
    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        clearAncestors()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        clearAncestors()
    }

    func clearAncestors() {
        guard bounds.height > 1 else { return }
        var current = superview
        var steps = 0
        while let view = current, steps < 6 {
            if view.bounds.height > 360 { break }
            view.backgroundColor = .clear
            view.isOpaque = false
            current = view.superview
            steps += 1
        }
    }
}

/// Full-screen pages. Each photo can be pinched to zoom.
struct ItemPhotoZoomScreen: View {
    let photos: [DraftPhoto]
    @State var page: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            TabView(selection: $page) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    ZoomablePhoto(data: photo.imageData)
                        .tag(index)
                        .accessibilityLabel("Photo \(index + 1) of \(photos.count)")
                }
            }
            .tabViewStyle(.page)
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
        }
    }
}

struct ZoomablePhoto: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> ZoomScrollView {
        let view = ZoomScrollView()
        view.imageView.image = UIImage(data: data)
        return view
    }

    func updateUIView(_ view: ZoomScrollView, context: Context) {
        view.imageView.image = UIImage(data: data)
    }
}

final class ZoomScrollView: UIScrollView, UIScrollViewDelegate {
    let imageView = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        delegate = self
        minimumZoomScale = 1
        maximumZoomScale = 5
        bouncesZoom = true
        backgroundColor = .black
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if zoomScale == 1 {
            imageView.frame = bounds
        }
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }
}
