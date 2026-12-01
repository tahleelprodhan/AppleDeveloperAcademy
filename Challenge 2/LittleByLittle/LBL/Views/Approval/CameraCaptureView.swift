import SwiftUI
import UIKit
import PhotosUI

/// Screen 10: a full-screen camera for photographing the finished chore. Real devices
/// get the actual camera with our own overlay chrome (cancel, instructions, shutter),
/// since the stock camera UI doesn't look anything like the mockup. The Simulator has no
/// camera, so it falls back to the photo library instead, per the brief.
struct CameraCaptureView: View {
    let chore: Chore
    var onCapture: (UIImage) -> Void
    var onCancel: () -> Void

    var body: some View {
        Group {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                CameraPicker(choreTitle: chore.title, onCapture: onCapture, onCancel: onCancel)
            } else {
                PhotoLibraryFallback(onPick: onCapture, onCancel: onCancel)
            }
        }
        .ignoresSafeArea()
        .background(DesignSystem.Colors.cameraBackground)
    }
}

/// Wraps UIImagePickerController's real camera, replacing its default controls with our
/// own SwiftUI overlay.
private struct CameraPicker: UIViewControllerRepresentable {
    let choreTitle: String
    let onCapture: (UIImage) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        picker.showsCameraControls = false

        let overlay = CameraOverlayView(
            choreTitle: choreTitle,
            onShutter: { [weak picker] in picker?.takePicture() },
            onCancel: onCancel
        )
        let hosting = UIHostingController(rootView: overlay)
        hosting.view.backgroundColor = .clear
        hosting.view.frame = UIScreen.main.bounds
        picker.cameraOverlayView = hosting.view
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onCapture: onCapture) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onCapture: (UIImage) -> Void
        init(onCapture: @escaping (UIImage) -> Void) { self.onCapture = onCapture }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                onCapture(image)
            }
        }
    }
}

/// The dark chrome drawn on top of the live camera feed: cancel, the "take a photo of..."
/// pill, yellow corner brackets, the reminder text, and the shutter button.
private struct CameraOverlayView: View {
    let choreTitle: String
    let onShutter: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Button("Cancel", action: onCancel)
                    .foregroundStyle(.white)
                    .font(.subheadline.bold())
                Spacer()
            }
            .padding()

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

            Spacer()

            Text("Make sure the finished chore is clearly visible")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.85))

            Button(action: onShutter) {
                Circle()
                    .strokeBorder(.white.opacity(0.6), lineWidth: 4)
                    .frame(width: 84, height: 84)
                    .overlay(Circle().fill(.white).frame(width: 68, height: 68))
            }
            .padding(.bottom, 40)
            .accessibilityLabel("Take photo")
        }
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

/// Simulator (and any device without a camera) falls back to picking an existing photo.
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
