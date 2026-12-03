import SwiftUI
import SwiftData

/// Coordinates screens 10 and 11: capture a photo, then review it before uploading.
/// Uploading doesn't approve the chore — it just moves it to "waiting for parent"; a
/// parent still has to approve or reject it from ParentReviewView.
struct PhotoApprovalFlow: View {
    let chore: Chore
    var onSubmitted: () -> Void
    var onCancel: () -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var capturedImage: UIImage?

    var body: some View {
        if let capturedImage {
            PhotoReviewView(
                chore: chore,
                image: capturedImage,
                onUpload: { submit(capturedImage) },
                onRetake: { self.capturedImage = nil }
            )
        } else {
            CameraCaptureView(
                chore: chore,
                onCapture: { capturedImage = $0 },
                onCancel: onCancel
            )
        }
    }

    private func submit(_ image: UIImage) {
        chore.pendingPhoto = ImageCompression.jpegData(from: image)
        chore.status = .waitingForParent
        chore.submittedAt = .now
        onSubmitted()
    }
}
