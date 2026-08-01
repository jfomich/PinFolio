import UIKit
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

enum StickerError: LocalizedError {
    case noSubject
    case failed

    var errorDescription: String? {
        switch self {
        case .noSubject: "Couldn't spot a pin in that photo."
        case .failed: "Something went wrong while cutting out the sticker."
        }
    }
}

enum StickerMaker {

    /// Lifts the foreground subject out of a photo and adds a white die-cut
    /// sticker border. Returns an image with transparency, ready to PNG.
    /// Heavy work runs off the main thread.
    static func makeSticker(from source: UIImage, border: CGFloat = 22) async throws -> UIImage {
        try await Task.detached(priority: .userInitiated) {
            // 1. Normalize orientation + downscale for speed.
            let maxSide: CGFloat = 2200
            let size = source.size
            let scale = min(1, maxSide / max(size.width, size.height))
            let targetSize = CGSize(width: floor(size.width * scale), height: floor(size.height * scale))
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = false
            let normalized = UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
                source.draw(in: CGRect(origin: .zero, size: targetSize))
            }
            guard let cg = normalized.cgImage else { throw StickerError.failed }

            // 2. Ask Vision for the foreground subject (same API behind the
            //    "lift subject" effect everyone demos).
            let request = VNGenerateForegroundInstanceMaskRequest()
            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            try handler.perform([request])
            guard let observation = request.results?.first, !observation.allInstances.isEmpty else {
                throw StickerError.noSubject
            }
            let buffer = try observation.generateMaskedImage(
                ofInstances: observation.allInstances,
                from: handler,
                croppedToInstancesExtent: true
            )

            // 3. White die-cut border: dilate the cutout's alpha, paint it
            //    white, then composite the cutout back on top.
            let cutout = CIImage(cvPixelBuffer: buffer)

            let dilate = CIFilter.morphologyMaximum()
            dilate.inputImage = cutout
            dilate.radius = Float(border)
            guard let dilated = dilate.outputImage else { throw StickerError.failed }

            let white = CIImage(color: .white).cropped(to: dilated.extent)
            let ring = CIFilter.sourceInCompositing()
            ring.inputImage = white
            ring.backgroundImage = dilated
            guard let borderLayer = ring.outputImage else { throw StickerError.failed }

            let composite = CIFilter.sourceOverCompositing()
            composite.inputImage = cutout
            composite.backgroundImage = borderLayer
            guard let finalImage = composite.outputImage else { throw StickerError.failed }

            let context = CIContext()
            guard let outCG = context.createCGImage(finalImage, from: dilated.extent) else {
                throw StickerError.failed
            }
            return UIImage(cgImage: outCG)
        }.value
    }

    /// Fallback when Vision can't find a subject: a rounded "patch" version
    /// of the full photo, so the flow never dead-ends.
    static func roundedFallback(from source: UIImage, corner: CGFloat = 60) -> UIImage {
        let maxSide: CGFloat = 1400
        let size = source.size
        let scale = min(1, maxSide / max(size.width, size.height))
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            let rect = CGRect(origin: .zero, size: target)
            UIBezierPath(roundedRect: rect, cornerRadius: corner).addClip()
            source.draw(in: rect)
        }
    }

    /// Keeps stored stickers a sensible size so binder pages stay snappy.
    static func downscaled(_ image: UIImage, maxSide: CGFloat = 1200) -> UIImage {
        let size = image.size
        guard max(size.width, size.height) > maxSide else { return image }
        let scale = maxSide / max(size.width, size.height)
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
