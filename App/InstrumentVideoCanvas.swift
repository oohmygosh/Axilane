import CoreGraphics
import CoreImage
import CoreVideo
import Foundation
import ImageIO

/// Shared canvas for Ninebot JPEG and Ninebot/ZEEHO H.264 outputs. Used only on the output queue.
final class InstrumentVideoCanvas {
    private var bmsImage: CGImage?
    private var bmsOverlay: CIImage?
    private let colorSpace = CGColorSpaceCreateDeviceRGB()
    private var scaledOverlay: CGImage?
    private var scaledOverlaySourceID: ObjectIdentifier?
    private var scaledOverlaySize = (0, 0)
    private var bmsConfiguration = ANTBMSCardConfiguration()
    private lazy var compositor = CIContext(options: [.useSoftwareRenderer: true, .cacheIntermediates: false])
    private let pool = InstrumentPixelBufferPool()
    private var fittedSource: CVPixelBuffer?
    private var fittedBuffer: CVPixelBuffer?
    private var fittedWidth = 0
    private var fittedHeight = 0
    private var cachedJPEG: Data?
    private var cachedBounds: CGRect?

    func setBMSOverlay(_ image: CGImage?, configuration: ANTBMSCardConfiguration) {
        if image.map({ ObjectIdentifier($0 as AnyObject) }) != scaledOverlaySourceID {
            scaledOverlay = nil; scaledOverlaySourceID = nil; scaledOverlaySize = (0, 0)
        }
        bmsImage = image
        bmsOverlay = image.map { CIImage(cgImage: $0) }
        bmsConfiguration = configuration
        cachedJPEG = nil
        fittedSource = nil; fittedBuffer = nil
    }

    func reset() {
        bmsImage = nil; bmsOverlay = nil
        releaseTransientBuffers()
    }

    func releaseTransientBuffers() {
        scaledOverlay = nil; scaledOverlaySourceID = nil; scaledOverlaySize = (0, 0)
        fittedSource = nil; fittedBuffer = nil; cachedJPEG = nil; cachedBounds = nil
        pool.reset(); compositor.clearCaches()
    }

    func jpeg(_ image: CVPixelBuffer, in bounds: CGRect, refresh: Bool) -> Data? {
        if refresh || cachedJPEG == nil || cachedBounds != bounds {
            cachedJPEG = autoreleasepool {
                compositor.jpegRepresentation(of: fittedCanvas(image, in: bounds), colorSpace: colorSpace,
                    options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.8])
            }
            cachedBounds = bounds
        }
        return cachedJPEG
    }

    enum CanvasError: LocalizedError {
        case allocation(CVReturn)
        case poolBusy
        var errorDescription: String? {
            switch self { case .allocation(let status): "无法分配仪表缩放画面（\(status)）"; case .poolBusy: "仪表缩放缓冲池已满" }
        }
    }

    func fittedImage(_ image: CVPixelBuffer, width: Int, height: Int) throws -> CVPixelBuffer {
        if bmsOverlay == nil, CVPixelBufferGetWidth(image) == width, CVPixelBufferGetHeight(image) == height { return image }
        if let fittedSource, fittedSource === image, let fittedBuffer, fittedWidth == width, fittedHeight == height { return fittedBuffer }
        let (status, buffer) = pool.makeBuffer(width: width, height: height)
        if status == kCVReturnWouldExceedAllocationThreshold { throw CanvasError.poolBusy }
        guard status == kCVReturnSuccess, let buffer else { throw CanvasError.allocation(status) }
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        let direct = CVPixelBufferGetWidth(image) == width && CVPixelBufferGetHeight(image) == height && CVPixelBufferGetPixelFormatType(image) == kCVPixelFormatType_32BGRA && !CVPixelBufferIsPlanar(image)
        if !(direct && bmsImage.map { compositeDirect(source: image, destination: buffer, overlay: $0, in: bounds) } == true) {
            autoreleasepool { compositor.render(fittedCanvas(image, in: bounds), to: buffer, bounds: bounds, colorSpace: colorSpace) }
        }
        fittedSource = image; fittedBuffer = buffer; fittedWidth = width; fittedHeight = height
        return buffer
    }

    private func preparedOverlay(_ overlay: CGImage, width: Int, height: Int) -> CGImage? {
        let sourceID = ObjectIdentifier(overlay as AnyObject)
        if let scaledOverlay, scaledOverlaySourceID == sourceID, scaledOverlaySize == (width, height) {
            return scaledOverlay
        }
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else { return nil }
        context.interpolationQuality = .high
        context.draw(overlay, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let created = context.makeImage() else { return nil }
        scaledOverlay = created
        scaledOverlaySourceID = sourceID
        scaledOverlaySize = (width, height)
        return created
    }

    private func compositeDirect(source: CVPixelBuffer, destination: CVPixelBuffer, overlay: CGImage, in bounds: CGRect) -> Bool {
        autoreleasepool {
            guard CVPixelBufferLockBaseAddress(source, .readOnly) == kCVReturnSuccess else { return false }
            defer { CVPixelBufferUnlockBaseAddress(source, .readOnly) }
            guard CVPixelBufferLockBaseAddress(destination, []) == kCVReturnSuccess else { return false }
            defer { CVPixelBufferUnlockBaseAddress(destination, []) }
            guard let srcBase = CVPixelBufferGetBaseAddress(source),
                  let dstBase = CVPixelBufferGetBaseAddress(destination) else { return false }
            let width = Int(bounds.width)
            let height = Int(bounds.height)
            let srcRowBytes = CVPixelBufferGetBytesPerRow(source)
            let dstRowBytes = CVPixelBufferGetBytesPerRow(destination)
            let copyBytes = width * 4
            guard width > 0, height > 0, srcRowBytes >= copyBytes, dstRowBytes >= copyBytes else { return false }
            if srcRowBytes == dstRowBytes {
                memcpy(dstBase, srcBase, dstRowBytes * height)
            } else {
                for row in 0..<height {
                    memcpy(dstBase.advanced(by: row * dstRowBytes),
                           srcBase.advanced(by: row * srcRowBytes),
                           copyBytes)
                }
            }
            let rawFrame = bmsConfiguration.overlayFrame(in: bounds, imageSize: CGSize(width: overlay.width, height: overlay.height))
            guard rawFrame.width >= 1, rawFrame.height >= 1 else { return true }
            let overlayWidth = max(1, Int(rawFrame.width.rounded()))
            let overlayHeight = max(1, Int(rawFrame.height.rounded()))
            guard overlayWidth <= width, overlayHeight <= height,
                  let prepared = preparedOverlay(overlay, width: overlayWidth, height: overlayHeight) else { return false }
            let drawX = min(max(0, Int(rawFrame.minX.rounded())), width - overlayWidth)
            let drawY = min(max(0, Int(rawFrame.minY.rounded())), height - overlayHeight)
            let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
            guard let context = CGContext(
                data: dstBase,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: dstRowBytes,
                space: colorSpace,
                bitmapInfo: bitmapInfo
            ) else { return false }
            context.interpolationQuality = .none
            // The CGContext owns the complete destination span; a right-edge subpointer
            // with the original stride may extend past the last row of the pixel buffer.
            context.draw(prepared, in: CGRect(x: drawX, y: height - drawY - overlayHeight,
                                              width: overlayWidth, height: overlayHeight))
            return true
        }
    }

    func fittedCanvas(_ image: CVPixelBuffer, in bounds: CGRect) -> CIImage {
        let source = CIImage(cvPixelBuffer: image)
        let canvas: CIImage
        if source.extent == bounds {
            canvas = source
        } else {
            let scale = min(bounds.width / source.extent.width, bounds.height / source.extent.height)
            let scaled = source.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            let positioned = scaled.transformed(by: CGAffineTransform(
                translationX: (bounds.width - scaled.extent.width) / 2,
                y: (bounds.height - scaled.extent.height) / 2))
            canvas = positioned.composited(over: CIImage(color: .black)).cropped(to: bounds)
        }
        guard let bmsOverlay else { return canvas }
        return BMSVideoCompositor.composite(bmsOverlay, configuration: bmsConfiguration, over: canvas, in: bounds)
    }
}

/// Core Image uses bottom-left coordinates; the shared configuration returns a top-left frame.
enum BMSVideoCompositor {
    static func composite(_ overlay: CIImage?, configuration: ANTBMSCardConfiguration,
                          over canvas: CIImage, in bounds: CGRect) -> CIImage {
        guard let overlay else { return canvas }
        let frame = configuration.overlayFrame(in: bounds, imageSize: overlay.extent.size)
        guard frame.width > 0, frame.height > 0 else { return canvas }
        let normalized = overlay.transformed(by: CGAffineTransform(translationX: -overlay.extent.minX, y: -overlay.extent.minY))
        let scaled = normalized.transformed(by: CGAffineTransform(scaleX: frame.width / overlay.extent.width,
                                                                  y: frame.height / overlay.extent.height))
        let positioned = scaled.transformed(by: CGAffineTransform(translationX: frame.minX,
            y: bounds.maxY - (frame.maxY - bounds.minY)))
        return positioned.composited(over: canvas).cropped(to: bounds)
    }
}
