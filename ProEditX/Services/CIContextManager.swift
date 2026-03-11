//
//  CIContextManager.swift
//  ProEditX
//
//  Metal-backed CIContext for high-performance rendering (no lag).
//

import CoreImage
import Metal
import CoreVideo

final class CIContextManager {
    static let shared = CIContextManager()

    private let metalDevice: MTLDevice?
    let context: CIContext

    private init() {
        self.metalDevice = MTLCreateSystemDefaultDevice()
        if let device = metalDevice {
            self.context = CIContext(mtlDevice: device, options: [
                .useSoftwareRenderer: false,
                .cacheIntermediates: false
            ])
        } else {
            self.context = CIContext(options: [.useSoftwareRenderer: false])
        }
    }
}

// CIContext non ha createCVPixelBuffer(from:) nativo; lo aggiungiamo come estensione.
extension CIContext {
    func createCVPixelBuffer(from image: CIImage) -> CVPixelBuffer? {
        let width = Int(image.extent.width)
        let height = Int(image.extent.height)
        guard width > 0, height > 0 else { return nil }
        var buffer: CVPixelBuffer?
        let attrs: [String: Any] = [
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
        ]
        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            width,
            height,
            kCVPixelFormatType_32BGRA,
            attrs as CFDictionary,
            &buffer
        )
        guard status == kCVReturnSuccess, let out = buffer else { return nil }
        render(image, to: out)
        return out
    }
}
