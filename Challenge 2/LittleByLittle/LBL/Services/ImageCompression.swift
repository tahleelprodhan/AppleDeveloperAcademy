import UIKit

/// Goal photos and chore photos only need to look good at the small sizes the mockups
/// use, so we downscale and JPEG-compress before saving — keeping SwiftData's on-device
/// store small instead of storing full-resolution camera/library images.
enum ImageCompression {
    static func jpegData(from image: UIImage, maxDimension: CGFloat = 1200, quality: CGFloat = 0.7) -> Data? {
        let resized = resized(image, maxDimension: maxDimension)
        return resized.jpegData(compressionQuality: quality)
    }

    private static func resized(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let largestSide = max(image.size.width, image.size.height)
        guard largestSide > maxDimension else { return image }

        let scale = maxDimension / largestSide
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
