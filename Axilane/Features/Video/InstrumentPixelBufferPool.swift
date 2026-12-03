import CoreVideo
import Foundation

/// Confined to an output session's codec queue. The encoder retains its submitted buffers;
/// CoreVideo only recycles them after their last reference is released.
final class InstrumentPixelBufferPool {
    private var pool: CVPixelBufferPool?
    private var width = 0
    private var height = 0

    func makeBuffer(width: Int, height: Int) -> (CVReturn, CVPixelBuffer?) {
        if self.width != width || self.height != height {
            pool = nil; self.width = width; self.height = height
        }
        if pool == nil {
            let attributes: [CFString: Any] = [
                kCVPixelBufferWidthKey: width, kCVPixelBufferHeightKey: height,
                kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA,
                kCVPixelBufferIOSurfacePropertiesKey: [:]
            ]
            var created: CVPixelBufferPool?
            if CVPixelBufferPoolCreate(kCFAllocatorDefault, nil, attributes as CFDictionary, &created) == kCVReturnSuccess {
                pool = created
            }
        }
        var buffer: CVPixelBuffer?
        if let pool {
            let auxiliary = [kCVPixelBufferPoolAllocationThresholdKey: 4] as CFDictionary
            let status = CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(kCFAllocatorDefault, pool, auxiliary, &buffer)
            return (status, buffer)
        }
        return (kCVReturnAllocationFailed, nil)
    }

    func reset() { pool = nil; width = 0; height = 0 }
}


/// Cross-queue latest-value delivery. Replaces pending payload rather than retaining a backlog.
final class LatestWork<Value> {
    private let lock = NSLock()
    private var latest: Value?
    private var scheduled = false
    func submit(_ value: Value, on queue: DispatchQueue, consume: @escaping (Value) -> Void) {
        lock.lock(); latest = value
        if scheduled { lock.unlock(); return }
        scheduled = true; lock.unlock()
        queue.async { [self] in
            lock.lock(); let next = latest; latest = nil; scheduled = false; lock.unlock()
            if let next { autoreleasepool { consume(next) } }
        }
    }
}
