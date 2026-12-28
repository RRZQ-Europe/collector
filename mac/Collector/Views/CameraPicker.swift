import AppKit
@preconcurrency import AVFoundation
import SwiftUI

/// Camera capture for a collection icon or an item photo.
struct CameraPicker: View {
    var onCapture: (Data) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var camera = MacCameraController()

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color.black
                if camera.isRunning {
                    CameraPreview(session: camera.session)
                } else if let message = camera.errorMessage {
                    Text(message)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding()
                } else {
                    ProgressView("Starting camera")
                        .tint(.white)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Take Photo") {
                    camera.capture { data in
                        if let data {
                            onCapture(data)
                        }
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!camera.isRunning || camera.isCapturing)
            }
            .padding()
        }
        .frame(minWidth: 640, minHeight: 480)
        .onAppear { camera.start() }
        .onDisappear { camera.stop() }
    }
}

private struct CameraPreview: NSViewRepresentable {
    let session: AVCaptureSession

    func makeNSView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateNSView(_ nsView: PreviewView, context: Context) {
        nsView.previewLayer.session = session
    }

    final class PreviewView: NSView {
        let previewLayer = AVCaptureVideoPreviewLayer()

        override init(frame frameRect: NSRect) {
            super.init(frame: frameRect)
            wantsLayer = true
            previewLayer.frame = bounds
            layer?.addSublayer(previewLayer)
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func layout() {
            super.layout()
            previewLayer.frame = bounds
        }
    }
}

@MainActor
final class MacCameraController: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    nonisolated(unsafe) let session = AVCaptureSession()
    @Published var isRunning = false
    @Published var isCapturing = false
    @Published var errorMessage: String?

    private let output = AVCapturePhotoOutput()
    private var captureHandler: ((Data?) -> Void)?
    private var configured = false

    func start() {
        errorMessage = nil
        guard CollectorCamera.isAvailable else {
            errorMessage = String(localized: "This Mac has no camera. Choose a photo from your library instead.")
            return
        }
        if !configured {
            configure()
        }
        guard configured else { return }
        DispatchQueue.global(qos: .userInitiated).async { [session] in
            if !session.isRunning {
                session.startRunning()
            }
            Task { @MainActor in
                self.isRunning = session.isRunning
            }
        }
    }

    func stop() {
        DispatchQueue.global(qos: .userInitiated).async { [session] in
            if session.isRunning {
                session.stopRunning()
            }
        }
        isRunning = false
    }

    func capture(completion: @escaping (Data?) -> Void) {
        guard isRunning, !isCapturing else { return }
        isCapturing = true
        captureHandler = completion
        let settings = AVCapturePhotoSettings()
        output.capturePhoto(with: settings, delegate: self)
    }

    nonisolated func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        let data = photo.fileDataRepresentation()
        Task { @MainActor in
            self.isCapturing = false
            let handler = self.captureHandler
            self.captureHandler = nil
            handler?(error == nil ? data : nil)
        }
    }

    private func configure() {
        session.beginConfiguration()
        session.sessionPreset = .photo
        defer { session.commitConfiguration() }

        guard let device = AVCaptureDevice.default(for: .video) else {
            errorMessage = String(localized: "This Mac has no camera. Choose a photo from your library instead.")
            return
        }
        do {
            let input = try AVCaptureDeviceInput(device: device)
            guard session.canAddInput(input), session.canAddOutput(output) else {
                errorMessage = String(localized: "The camera could not be opened.")
                return
            }
            session.addInput(input)
            session.addOutput(output)
            configured = true
        } catch {
            errorMessage = String(localized: "The camera could not be opened.")
        }
    }
}
