//
//  MaskingView.swift
//  ProEditX
//
//  Manual drag gestures for drawing mask + AI auto-mask via Vision (person segmentation / object detection).
//  Integrates with other tools for selective application.
//

import SwiftUI
import UIKit
import Vision
import CoreImage

/// Mask data: either manual path or AI-generated image.
enum MaskSource: Equatable {
    case manual(Data)
    case aiPersonSegmentation
    case aiObjectDetection(boundingBox: CGRect)
}

struct MaskingView: View {
    @Binding var maskImage: UIImage?
    @Binding var isActive: Bool
    /// Source image for AI auto-mask (person segmentation).
    var sourceImage: UIImage?
    var onMaskDrawn: ((UIImage) -> Void)?

    @State private var currentPath = Path()
    @State private var paths: [Path] = []
    @State private var useAIMask = false
    @State private var isGeneratingMask = false
    @State private var lastAIMask: UIImage?

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button("Cancel") { isActive = false }
                Spacer()
                Text("Mask")
                    .font(.headline)
                Spacer()
                Button("AI Auto") {
                    useAIMask = true
                    generateAIMask(from: sourceImage)
                }
                .disabled(sourceImage == nil || isGeneratingMask)
            }
            .padding(.horizontal)

            if isGeneratingMask {
                ProgressView("Generating mask…")
                    .padding()
            }

            ZStack {
                if let img = maskImage ?? lastAIMask {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                }
                Canvas { context, size in
                    let style = StrokeStyle(lineWidth: 24, lineCap: .round, lineJoin: .round)
                    for path in paths {
                        context.stroke(path, with: .color(.white), style: style)
                    }
                    context.stroke(currentPath, with: .color(.white), style: style)
                }
                .opacity(0.8)
                .gesture(
                    DragGesture(minimumDistance: 2)
                        .onChanged { value in
                            if useAIMask { return }
                            if value.translation.width + value.translation.height == 0 {
                                currentPath.move(to: value.startLocation)
                            } else {
                                currentPath.addLine(to: value.location)
                            }
                        }
                        .onEnded { _ in
                            if !currentPath.isEmpty {
                                paths.append(currentPath)
                                currentPath = Path()
                                renderPathsToMaskImage(size: CGSize(width: 1024, height: 1024))
                            }
                        }
                )
            }
            .frame(maxHeight: 400)
            .background(Color.black.opacity(0.3))

            HStack {
                Button("Clear") {
                    paths = []
                    currentPath = Path()
                    lastAIMask = nil
                    maskImage = nil
                }
                Spacer()
                Button("Done") {
                    if let m = maskImage ?? lastAIMask {
                        onMaskDrawn?(m)
                    }
                    isActive = false
                }
            }
            .padding()
        }
        .padding()
        .background(Color(UIColor.systemBackground))
    }

    private func renderPathsToMaskImage(size: CGSize) {
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            ctx.cgContext.setFillColor(UIColor.black.cgColor)
            ctx.cgContext.fill(CGRect(origin: .zero, size: size))
            ctx.cgContext.setStrokeColor(UIColor.white.cgColor)
            ctx.cgContext.setLineWidth(24)
            let scaleX = size.width / 400
            let scaleY = size.height / 400
            ctx.cgContext.scaleBy(x: scaleX, y: scaleY)
            for path in paths {
                ctx.cgContext.addPath(path.cgPath)
                ctx.cgContext.strokePath()
            }
        }
        maskImage = img
    }

    private func generateAIMask(from image: UIImage?) {
        guard let img = image, let cgImage = img.cgImage else { return }
        isGeneratingMask = true
        Task {
            let request = VNGeneratePersonSegmentationRequest()
            request.qualityLevel = .accurate
            request.outputPixelFormat = kCVPixelFormatType_OneComponent8
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
                if let result = request.results?.first {
                    let buffer = result.pixelBuffer
                    let ci = CIImage(cvPixelBuffer: buffer)
                    let context = CIContext()
                    guard let cg = context.createCGImage(ci, from: ci.extent) else {
                        await MainActor.run { isGeneratingMask = false }
                        return
                    }
                    let mask = UIImage(cgImage: cg)
                    await MainActor.run {
                        lastAIMask = mask
                        maskImage = mask
                        isGeneratingMask = false
                    }
                } else {
                    await MainActor.run { isGeneratingMask = false }
                }
            } catch {
                await MainActor.run { isGeneratingMask = false }
            }
        }
    }
}
