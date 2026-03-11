//
//  LayerStackService.swift
//  ProEditX
//
//  Applies all layers non-destructively to produce preview/export image.
//

import Foundation
import UIKit
import CoreImage

/// Composes preview or export by applying all edit layers in order.
enum LayerStackService {

    /// Apply all layers to the given image. Uses Metal CIContext for performance.
    /// - Parameters:
    ///   - image: Source UIImage (supports RAW-rendered and 4K).
    ///   - layers: Ordered array of edit layers.
    ///   - maskProvider: Optional closure to resolve mask image by identifier.
    /// - Returns: Rendered UIImage or nil on failure.
    static func applyAllLayers(
        to image: UIImage,
        layers: [EditLayer],
        maskProvider: ((String) -> UIImage?)? = nil,
        ciContext: CIContext = CIContextManager.shared.context
    ) async -> UIImage? {
        guard let sourceCG = image.cgImage else { return image }
        var currentCIImage = CIImage(cgImage: sourceCG)

        for layer in layers {
            let maskImage: CIImage? = layer.maskIdentifier.flatMap { id in
                maskProvider?(id).flatMap { img in img.cgImage.map { CIImage(cgImage: $0) } }
            }
            if let result = apply(layer, to: currentCIImage, mask: maskImage, ciContext: ciContext) {
                currentCIImage = result
            }
        }

        return await Task.detached {
            guard let cgImage = ciContext.createCGImage(currentCIImage, from: currentCIImage.extent) else { return nil }
            return UIImage(cgImage: cgImage)
        }.value
    }

    private static func apply(_ layer: EditLayer, to image: CIImage, mask: CIImage?, ciContext: CIContext) -> CIImage? {
        switch layer.toolType {
        case .skinSmooth:
            return BeautyTools.applySkinSmoothing(to: image, intensity: layer.parameters.skinSmoothIntensity ?? 0.5, mask: mask, ciContext: ciContext)
        case .vividDetails:
            return BeautyTools.applyVividDetails(to: image, sharpenAmount: layer.parameters.sharpenAmount ?? 0.2, contrast: layer.parameters.contrast ?? 0.1, brilliance: layer.parameters.brilliance ?? 0.1, noiseReduction: layer.parameters.noiseReduction, mask: mask, ciContext: ciContext)
        case .curves:
            return applyCurves(to: image, shadows: layer.parameters.shadows ?? 0.5, midtones: layer.parameters.midtones ?? 0.5, highlights: layer.parameters.highlights ?? 0.5, ciContext: ciContext)
        case .aiRemove:
            // AI remove is handled separately (async model/API); pass-through here
            return image
        case .mask, .multiTrack:
            // Mask/multiTrack are structural; no direct CIFilter here
            return image
        }
    }

    private static func applyCurves(to image: CIImage, shadows: Double, midtones: Double, highlights: Double, ciContext: CIContext) -> CIImage? {
        let exp = CIFilter(name: "CIExposureAdjust")
        exp?.setValue(image, forKey: kCIInputImageKey)
        let shadowOffset = (shadows - 0.5) * 2
        exp?.setValue(NSNumber(value: shadowOffset), forKey: kCIInputEVKey)
        guard let exposed = exp?.outputImage else { return image }

        let gamma = CIFilter(name: "CIGammaAdjust")
        gamma?.setValue(exposed, forKey: kCIInputImageKey)
        gamma?.setValue(NSNumber(value: 0.5 + (midtones - 0.5) * 1.5), forKey: "inputPower")
        guard let mid = gamma?.outputImage else { return exposed }

        let highlight = CIFilter(name: "CIExposureAdjust")
        highlight?.setValue(mid, forKey: kCIInputImageKey)
        highlight?.setValue(NSNumber(value: (highlights - 0.5) * 2), forKey: kCIInputEVKey)
        return highlight?.outputImage ?? mid
    }
}
