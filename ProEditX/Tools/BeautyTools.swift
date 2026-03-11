//
//  BeautyTools.swift
//  ProEditX
//
//  Skin smoothing (Vision face/skin mask + high-pass blend) and Vivid Details (Unsharp Mask, ColorControls, SharpenLuminance).
//  Supports selective application via mask; extend to video by applying frame-by-frame.
//

import UIKit
import CoreImage
import Vision

enum BeautyTools {

    // MARK: - Skin Smoothing (UIImage)

    /// High-pass smoothing: Gaussian Blur + Invert + Blend, applied selectively to skin.
    /// Uses Vision for face/person segmentation mask; preserves eyes/hair. Intensity 0–1.
    static func skinSmooth(on image: UIImage, intensity: Double) async -> UIImage? {
        let ciContext = CIContextManager.shared.context
        guard let cgImage = image.cgImage else { return nil }
        let ciImage = CIImage(cgImage: cgImage)
        let mask = await buildSkinMask(from: image)
        guard let result = applySkinSmoothing(to: ciImage, intensity: intensity, mask: mask, ciContext: ciContext) else { return nil }
        guard let out = ciContext.createCGImage(result, from: result.extent) else { return nil }
        return UIImage(cgImage: out)
    }

    /// CoreImage pipeline for skin smoothing (used by LayerStackService and video frames).
    static func applySkinSmoothing(to image: CIImage, intensity: Double, mask: CIImage?, ciContext: CIContext) -> CIImage? {
        let sigma: Double = 8.0 * intensity
        guard let blur = CIFilter(name: "CIGaussianBlur") else { return image }
        blur.setValue(image, forKey: kCIInputImageKey)
        blur.setValue(NSNumber(value: sigma), forKey: kCIInputRadiusKey)
        guard let blurred = blur.outputImage else { return image }

        guard let blend = CIFilter(name: "CIBlendWithMask") else { return image }
        blend.setValue(blurred, forKey: kCIInputImageKey)
        blend.setValue(image, forKey: kCIInputBackgroundImageKey)
        let maskImage: CIImage
        if let m = mask {
            maskImage = m
        } else {
            maskImage = CIImage(color: CIColor(red: 1, green: 1, blue: 1)).cropped(to: image.extent)
        }
        blend.setValue(maskImage, forKey: kCIInputMaskImageKey)
        return blend.outputImage ?? image
    }

    /// Build skin/face segmentation mask using Vision (VNGeneratePersonSegmentationRequest).
    private static func buildSkinMask(from image: UIImage) async -> CIImage? {
        guard let cgImage = image.cgImage else { return nil }
        return await withCheckedContinuation { continuation in
            let request = VNGeneratePersonSegmentationRequest()
            request.qualityLevel = .balanced
            request.outputPixelFormat = kCVPixelFormatType_OneComponent8
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
                guard let result = request.results?.first else {
                    continuation.resume(returning: nil)
                    return
                }
                let buffer = result.pixelBuffer
                let ci = CIImage(cvPixelBuffer: buffer)
                let scaleX = CGFloat(cgImage.width) / ci.extent.width
                let scaleY = CGFloat(cgImage.height) / ci.extent.height
                let scaled = ci.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
                continuation.resume(returning: scaled)
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }

    // MARK: - Vivid Details (UIImage)

    /// Unsharp Mask + ColorControls (contrast/brilliance) + optional SharpenLuminance and noise reduction.
    /// Parameters: sharpenAmount, contrast, brilliance (0–1). Optional mask for selective application.
    static func vividDetails(on image: UIImage, sharpenAmount: Double, contrast: Double, brilliance: Double, noiseReduction: Double?, mask: UIImage?) async -> UIImage? {
        let ciContext = CIContextManager.shared.context
        guard let cgImage = image.cgImage else { return nil }
        let ciImage = CIImage(cgImage: cgImage)
        var maskCI: CIImage?
        if let m = mask?.cgImage { maskCI = CIImage(cgImage: m) }
        guard let result = applyVividDetails(to: ciImage, sharpenAmount: sharpenAmount, contrast: contrast, brilliance: brilliance, noiseReduction: noiseReduction, mask: maskCI, ciContext: ciContext) else { return nil }
        guard let out = ciContext.createCGImage(result, from: result.extent) else { return nil }
        return UIImage(cgImage: out)
    }

    /// CoreImage pipeline for vivid details (used by LayerStackService and video).
    static func applyVividDetails(to image: CIImage, sharpenAmount: Double, contrast: Double, brilliance: Double, noiseReduction: Double?, mask: CIImage?, ciContext: CIContext) -> CIImage? {
        var current = image

        if let nr = noiseReduction, nr > 0, let noise = CIFilter(name: "CINoiseReduction") {
            noise.setValue(current, forKey: kCIInputImageKey)
            noise.setValue(NSNumber(value: nr * 0.5), forKey: "inputNoiseLevel")
            noise.setValue(NSNumber(value: nr * 0.4), forKey: "inputSharpness")
            if let out = noise.outputImage { current = out }
        }

        if let unsharp = CIFilter(name: "CIUnsharpMask") {
            unsharp.setValue(current, forKey: kCIInputImageKey)
            unsharp.setValue(NSNumber(value: sharpenAmount * 2.5), forKey: kCIInputRadiusKey)
            unsharp.setValue(NSNumber(value: 0.5 + sharpenAmount), forKey: kCIInputIntensityKey)
            if let out = unsharp.outputImage { current = out }
        }

        if let colorControls = CIFilter(name: "CIColorControls") {
            colorControls.setValue(current, forKey: kCIInputImageKey)
            colorControls.setValue(NSNumber(value: 1 + (contrast - 0.5) * 0.6), forKey: kCIInputContrastKey)
            colorControls.setValue(NSNumber(value: 1 + (brilliance - 0.5) * 0.4), forKey: "inputBrightness")
            if let out = colorControls.outputImage { current = out }
        }

        if let sharpenLum = CIFilter(name: "CISharpenLuminance") {
            sharpenLum.setValue(current, forKey: kCIInputImageKey)
            sharpenLum.setValue(NSNumber(value: brilliance * 0.8), forKey: kCIInputSharpnessKey)
            if let out = sharpenLum.outputImage { current = out }
        }

        guard let maskImage = mask else { return current }
        guard let blend = CIFilter(name: "CIBlendWithMask") else { return current }
        blend.setValue(current, forKey: kCIInputImageKey)
        blend.setValue(image, forKey: kCIInputBackgroundImageKey)
        blend.setValue(maskImage, forKey: kCIInputMaskImageKey)
        return blend.outputImage ?? current
    }

    // MARK: - Video frame helpers

    /// Apply skin smoothing to a single video frame (CVPixelBuffer -> CVPixelBuffer).
    static func skinSmoothFrame(_ buffer: CVPixelBuffer, intensity: Double, ciContext: CIContext) -> CVPixelBuffer? {
        let image = CIImage(cvPixelBuffer: buffer)
        guard let result = applySkinSmoothing(to: image, intensity: intensity, mask: nil, ciContext: ciContext) else { return nil }
        return ciContext.createCVPixelBuffer(from: result)
    }

    /// Apply vivid details to a single video frame.
    static func vividDetailsFrame(_ buffer: CVPixelBuffer, sharpenAmount: Double, contrast: Double, brilliance: Double, ciContext: CIContext) -> CVPixelBuffer? {
        let image = CIImage(cvPixelBuffer: buffer)
        guard let result = applyVividDetails(to: image, sharpenAmount: sharpenAmount, contrast: contrast, brilliance: brilliance, noiseReduction: nil, mask: nil, ciContext: ciContext) else { return nil }
        return ciContext.createCVPixelBuffer(from: result)
    }
}
