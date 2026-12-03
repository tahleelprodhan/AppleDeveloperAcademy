import SwiftUI
import UIKit
import AVFoundation
import PhotosUI

/// Screen 10: a full-screen camera for photographing the finished chore.
///
/// Built on AVFoundation with a plain SwiftUI overlay. (An earlier version embedded
/// UIImagePickerController with a SwiftUI overlay whose hosting controller wasn't kept
/// alive, so on a real phone the shutter and Cancel stopped responding and the screen
/// froze.) Devices without a camera, like the Simulator, pick from the photo library.
struct CameraCaptureView: View {
    let chore: Chore
    var onCapture: (UIImage) -> Void
    var onCancel: () -> Void

    @State private var usePhotoLibrary = !CameraSession.isAvailable

    var body: some View {
        if usePhotoLibrary {
            PhotoLibraryFallback(onPick: onCapture, onCancel: onCancel)
                .ignoresSafeArea()
        } else {
            LiveCameraView(
                choreTitle: chore.title,
                onCapture: onCapture,
                onCancel: onCancel,
                onUseLibrary: { usePhotoLibrary = true }
            )
        }
    }
}

// MARK: - Live camera

private struct LiveCameraView: View {
    let choreTitle: String
    var onCapture: (UIImage) -> Void
    var onCancel: () -> Void
    var onUseLibrary: () -> Void

    @State private var camera = CameraModel()
    @State private var flash = false

    var body: some View {
        ZStack {
            DesignSystem.Colors.cameraBackground.ignoresSafeArea()

            switch camera.state {
            case .starting, .running:
                CameraPreview(session: camera.session.captureSession)
                    .ignoresSafeArea()
            case .denied:
                CameraMessage(
                    icon: "camera.fill",
                    title: "Turn on camera access",
                    message: "Allow Little By Little to use the camera in Settings, or choose a photo you already took.",
                    primaryTitle: "Open Settings",
                    primaryAction: {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    },
                    secondaryTitle: "Choose a photo",
                    secondaryAction: onUseLibrary
                )
            case .failed:
                CameraMessage(
                    icon: "exclamationmark.triangle.fill",
                    title: "The camera isn't available",
                    message: "Choose a photo you already took instead.",
                    primaryTitle: "Choose a photo",
                    primaryAction: onUseLibrary
                )
            }

            Color.white
                .opacity(flash ? 0.8 : 0)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            CameraOverlayView(
                choreTitle: choreTitle,
                showsCameraChrome: camera.state == .running || camera.state == .starting,
                canShoot: camera.state == .running && !camera.isCapturing,
                onShutter: shoot,
                onCancel: onCancel
            )
        }
        .task { await camera.start() }
        .onDisappear { camera.stop() }
        .onChange(of: camera.capturedPhoto) { _, photo in
            if let photo { onCapture(photo) }
        }
    }

    private func shoot() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.easeOut(duration: 0.05)) { flash = true }
        withAnimation(.easeIn(duration: 0.25).delay(0.05)) { flash = false }
        camera.capture()
    }
}

/// UI state for the camera; all AVFoundation work happens in CameraSession.
@MainActor
@Observable
private final class CameraModel {
    enum State { case starting, running, denied, failed }

    private(set) var state: State = .starting
    private(set) var isCapturing = false
    private(set) var capturedPhoto: UIImage?
    let session = CameraSession()

    func start() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else { state = .denied; return }
        default:
            state = .denied
            return
        }
        state = await session.start() ? .running : .failed
    }

    func stop() {
        session.stop()
    }

    func capture() {
        guard state == .running, !isCapturing else { return }
        isCapturing = true
        session.capturePhoto { [weak self] image in
            Task { @MainActor in
                guard let self else { return }
                self.isCapturing = false
                if let image { self.capturedPhoto = image }
            }
        }
    }
}

/// Owns the AVCaptureSession. Everything touching the session runs on one serial queue,
/// as AVFoundation requires; the only thing shared with the main thread is the session
/// object handed to the preview layer.
final class CameraSession: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    let captureSession = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let queue = DispatchQueue(label: "LBL.camera")
    private var isConfigured = false
    private var pendingCompletion: (@Sendable (UIImage?) -> Void)?

    static var isAvailable: Bool {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
    }

    /// Configures (once) and starts the session. Returns false if there's no usable camera.
    func start() async -> Bool {
        await withCheckedContinuation { continuation in
            queue.async {
                if !self.isConfigured { self.isConfigured = self.configure() }
                if self.isConfigured && !self.captureSession.isRunning { self.captureSession.startRunning() }
                continuation.resume(returning: self.isConfigured)
            }
        }
    }

    func stop() {
        queue.async {
            if self.captureSession.isRunning { self.captureSession.stopRunning() }
        }
    }

    func capturePhoto(completion: @escaping @Sendable (UIImage?) -> Void) {
        queue.async {
            guard self.captureSession.isRunning else { completion(nil); return }
            self.pendingCompletion = completion
            // The app is portrait-only, so photos are always taken upright.
            if let connection = self.photoOutput.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            self.photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = photo.fileDataRepresentation().flatMap(UIImage.init(data:))
        queue.async {
            let completion = self.pendingCompletion
            self.pendingCompletion = nil
            completion?(image)
        }
    }

    private func configure() -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else { return false }
        captureSession.beginConfiguration()
        defer { captureSession.commitConfiguration() }
        captureSession.sessionPreset = .photo
        guard captureSession.canAddInput(input), captureSession.canAddOutput(photoOutput) else { return false }
        captureSession.addInput(input)
        captureSession.addOutput(photoOutput)
        return true
    }
}

/// The live camera feed, filling the screen.
private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer {
            // swiftlint:disable:next force_cast
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

// MARK: - Overlay

/// The chrome drawn on top of the live camera feed: Cancel, the "take a photo of..."
/// pill, yellow corner brackets, the reminder text, and the shutter button.
private struct CameraOverlayView: View {
    let choreTitle: String
    var showsCameraChrome: Bool
    var canShoot: Bool
    let onShutter: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Button(action: onCancel) {
                    Text("Cancel")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(minHeight: DesignSystem.Metrics.minTapTarget)
                        .background(Color.black.opacity(0.45), in: Capsule())
                }
                Spacer()
            }
            .padding(.horizontal)
            .padding(.top, 8)

            if showsCameraChrome {
                VStack(spacing: 2) {
                    Text("Take a photo of the finished chore")
                        .font(.subheadline.bold())
                    Text(choreTitle)
                        .font(.caption)
                        .foregroundStyle(DesignSystem.Colors.accentYellow)
                }
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.6))
                .clipShape(Capsule())

                Spacer()

                CornerBrackets()
                    .stroke(DesignSystem.Colors.accentYellow, lineWidth: 3)
                    .frame(width: 260, height: 260)
                    .allowsHitTesting(false)

                Spacer()

                Text("Make sure the finished chore is clearly visible")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.35), in: Capsule())

                Button(action: onShutter) {
                    Circle()
                        .strokeBorder(.white.opacity(0.6), lineWidth: 4)
                        .frame(width: 84, height: 84)
                        .overlay(Circle().fill(.white).frame(width: 68, height: 68))
                }
                .disabled(!canShoot)
                .opacity(canShoot ? 1 : 0.5)
                .padding(.bottom, 24)
                .accessibilityLabel("Take photo")
            } else {
                Spacer()
            }
        }
    }
}

/// Shown instead of the feed when the camera can't be used.
private struct CameraMessage: View {
    let icon: String
    let title: String
    let message: String
    let primaryTitle: String
    let primaryAction: () -> Void
    var secondaryTitle: String?
    var secondaryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(DesignSystem.Colors.accentYellow)
            Text(title)
                .font(DesignSystem.Typography.headline(24))
                .foregroundStyle(.white)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            PrimaryButton(title: primaryTitle, action: primaryAction)
                .padding(.top, 8)
            if let secondaryTitle, let secondaryAction {
                Button(secondaryTitle, action: secondaryAction)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(minHeight: DesignSystem.Metrics.minTapTarget)
            }
        }
        .padding(32)
    }
}

/// Four yellow viewfinder-style corner brackets, drawn without any image assets.
private struct CornerBrackets: Shape {
    var length: CGFloat = 28

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func corner(at origin: CGPoint, dx: CGFloat, dy: CGFloat) {
            path.move(to: CGPoint(x: origin.x, y: origin.y + dy * length))
            path.addLine(to: origin)
            path.addLine(to: CGPoint(x: origin.x + dx * length, y: origin.y))
        }
        corner(at: CGPoint(x: rect.minX, y: rect.minY), dx: 1, dy: 1)
        corner(at: CGPoint(x: rect.maxX, y: rect.minY), dx: -1, dy: 1)
        corner(at: CGPoint(x: rect.minX, y: rect.maxY), dx: 1, dy: -1)
        corner(at: CGPoint(x: rect.maxX, y: rect.maxY), dx: -1, dy: -1)
        return path
    }
}

// MARK: - Photo library fallback

/// Devices without a camera (and the Simulator) pick an existing photo instead.
private struct PhotoLibraryFallback: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick, onCancel: onCancel) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPick: (UIImage) -> Void
        let onCancel: () -> Void

        init(onPick: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
            self.onPick = onPick
            self.onCancel = onCancel
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else {
                onCancel()
                return
            }
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                // Cast before hopping to main: UIImage is Sendable, the raw loaded object isn't.
                let image = object as? UIImage
                DispatchQueue.main.async {
                    if let image {
                        self.onPick(image)
                    } else {
                        self.onCancel()
                    }
                }
            }
        }
    }
}
