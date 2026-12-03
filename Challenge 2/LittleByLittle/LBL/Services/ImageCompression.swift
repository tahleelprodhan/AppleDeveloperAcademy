import UIKit

/// Shrinks and compresses photos before saving them. They're only shown small, so this
/// keeps the app's storage small instead of saving full-size camera photos.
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

        // Scale 1, so maxDimension is in pixels. The default is the screen's scale (3× on
        // most iPhones), which made "1200" photos 3600 pixels wide and about 9× too big.
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
