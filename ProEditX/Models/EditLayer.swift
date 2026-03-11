//
//  EditLayer.swift
//  ProEditX
//
//  Non-destructive edit layer: type, parameters, optional mask. Stack applied in order.
//

import Foundation
import CoreImage

/// Single non-destructive edit in the layer stack.
struct EditLayer: Identifiable, Codable, Equatable {
    var id: UUID
    var toolType: ToolType
    var parameters: EditParameters
    /// Optional mask resource ID or base64; nil = full image
    var maskIdentifier: String?
    var createdAt: Date

    init(id: UUID = UUID(), toolType: ToolType, parameters: EditParameters, maskIdentifier: String? = nil, createdAt: Date = Date()) {
        self.id = id
        self.toolType = toolType
        self.parameters = parameters
        self.maskIdentifier = maskIdentifier
        self.createdAt = createdAt
    }
}

/// Parameters for each tool; stored per layer.
struct EditParameters: Codable, Equatable {
    // Skin smooth
    var skinSmoothIntensity: Double?

    // Vivid details
    var sharpenAmount: Double?
    var contrast: Double?
    var brilliance: Double?
    var noiseReduction: Double?

    // Curves (simplified: shadows, midtones, highlights 0...1)
    var shadows: Double?
    var midtones: Double?
    var highlights: Double?

    // AI remove (no extra params; mask defines area)
    // Mask (stored elsewhere as image data)

    init(skinSmoothIntensity: Double? = nil, sharpenAmount: Double? = nil, contrast: Double? = nil, brilliance: Double? = nil, noiseReduction: Double? = nil, shadows: Double? = nil, midtones: Double? = nil, highlights: Double? = nil) {
        self.skinSmoothIntensity = skinSmoothIntensity
        self.sharpenAmount = sharpenAmount
        self.contrast = contrast
        self.brilliance = brilliance
        self.noiseReduction = noiseReduction
        self.shadows = shadows
        self.midtones = midtones
        self.highlights = highlights
    }

    static var empty: EditParameters { EditParameters() }
}
