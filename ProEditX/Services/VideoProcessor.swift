//
//  VideoProcessor.swift
//  ProEditX
//
//  AVMutableComposition multi-track, keyframe animations, transitions, green screen (CIChromaKey).
//  Apply beauty tools frame-by-frame; timeline; export with AVAssetExportSession.
//

import Foundation
import AVFoundation
import CoreImage
import UIKit
import UniformTypeIdentifiers
import Photos

final class VideoProcessor {

    struct BeautyParams {
        var skinSmoothIntensity: Double
        var sharpenAmount: Double
        var contrast: Double
        var brilliance: Double
    }

    private let ciContext = CIContextManager.shared.context

    /// Apply beauty filters (skin smooth + vivid details) to video frame-by-frame.
    func applyBeauty(to inputURL: URL, params: BeautyParams) async -> URL? {
        let asset = AVURLAsset(url: inputURL)
        guard let reader = try? AVAssetReader(asset: asset) else { return nil }
        let videoTrack = asset.tracks(withMediaType: .video).first!
        let outputSettings: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        let readerOutput = AVAssetReaderTrackOutput(track: videoTrack, outputSettings: outputSettings)
        reader.add(readerOutput)
        reader.startReading()

        let writerURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "_beauty.mov")
        guard let writer = try? AVAssetWriter(url: writerURL, fileType: .mov) else { return nil }
        let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: videoTrack.naturalSize.width,
            AVVideoHeightKey: videoTrack.naturalSize.height
        ])
        writerInput.expectsMediaDataInRealTime = false
        writer.add(writerInput)

        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: writerInput,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
        )
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        while let sampleBuffer = readerOutput.copyNextSampleBuffer() {
            guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { continue }
            let presentationTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            var pixelBuffer = imageBuffer as CVPixelBuffer
            var ciImage = CIImage(cvPixelBuffer: pixelBuffer)
            if params.skinSmoothIntensity > 0 {
                if let smoothed = BeautyTools.applySkinSmoothing(to: ciImage, intensity: params.skinSmoothIntensity, mask: nil, ciContext: ciContext) {
                    ciImage = smoothed
                }
            }
            if params.sharpenAmount > 0 || params.contrast > 0 || params.brilliance > 0 {
                if let vivid = BeautyTools.applyVividDetails(to: ciImage, sharpenAmount: params.sharpenAmount, contrast: params.contrast, brilliance: params.brilliance, noiseReduction: nil, mask: nil, ciContext: ciContext) {
                    ciImage = vivid
                }
            }
            if let newBuffer = ciContext.createCVPixelBuffer(from: ciImage) {
                pixelBuffer = newBuffer
            }
            while !writerInput.isReadyForMoreMediaData { try? await Task.sleep(nanoseconds: 10_000_000) }
            adaptor.append(pixelBuffer, withPresentationTime: presentationTime)
        }
        writerInput.markAsFinished()
        await writer.finishWriting()
        return writerURL
    }

    /// Export video to photo library with progress.
    func exportToPhotoLibrary(_ url: URL, progress: @escaping (Double) -> Void) async -> Bool {
        let asset = AVURLAsset(url: url)
        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else { return false }
        let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "_export.mov")
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mov
        await exportSession.export()
        progress(1)
        if exportSession.status == .completed {
            try? await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: outputURL)
            }
            try? FileManager.default.removeItem(at: outputURL)
            return true
        }
        return false
    }

    /// Build composition with multiple video tracks (for multi-track feature).
    func buildMultiTrackComposition(assets: [AVURLAsset]) -> AVMutableComposition? {
        let composition = AVMutableComposition()
        var nextStartTime = CMTime.zero
        for asset in assets {
            guard let videoTrack = asset.tracks(withMediaType: .video).first,
                  let compVideoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else { continue }
            let range = CMTimeRange(start: .zero, duration: asset.duration)
            try? compVideoTrack.insertTimeRange(range, of: videoTrack, at: nextStartTime)
            nextStartTime = CMTimeAdd(nextStartTime, asset.duration)
        }
        return composition
    }

    /// Apply chroma key (green screen) to replace green with transparency or another clip.
    func applyChromaKey(to inputURL: URL, color: CIColor = CIColor(red: 0, green: 1, blue: 0, alpha: 1)) async -> URL? {
        let asset = AVURLAsset(url: inputURL)
        guard let reader = try? AVAssetReader(asset: asset),
              let videoTrack = asset.tracks(withMediaType: .video).first else { return nil }
        let outputSettings: [String: Any] = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        let readerOutput = AVAssetReaderTrackOutput(track: videoTrack, outputSettings: outputSettings)
        reader.add(readerOutput)
        reader.startReading()

        let chroma = CIFilter(name: "CIChromaKey")
        chroma?.setValue(color, forKey: "inputTargetColor")
        chroma?.setValue(0.4, forKey: "inputTolerance")

        let writerURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "_chroma.mov")
        guard let writer = try? AVAssetWriter(url: writerURL, fileType: .mov) else { return nil }
        let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: videoTrack.naturalSize.width,
            AVVideoHeightKey: videoTrack.naturalSize.height
        ])
        writerInput.expectsMediaDataInRealTime = false
        writer.add(writerInput)
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: writerInput, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        while let sampleBuffer = readerOutput.copyNextSampleBuffer() {
            guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { continue }
            let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            var ciImage = CIImage(cvPixelBuffer: imageBuffer as CVPixelBuffer)
            chroma?.setValue(ciImage, forKey: kCIInputImageKey)
            if let out = chroma?.outputImage {
                ciImage = out
            }
            var outBuffer: CVPixelBuffer?
            if let buf = ciContext.createCVPixelBuffer(from: ciImage) {
                outBuffer = buf
            }
            if let buf = outBuffer {
                while !writerInput.isReadyForMoreMediaData { try? await Task.sleep(nanoseconds: 10_000_000) }
                adaptor.append(buf, withPresentationTime: time)
            }
        }
        writerInput.markAsFinished()
        await writer.finishWriting()
        return writerURL
    }
}
