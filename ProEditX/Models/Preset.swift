//
//  Preset.swift
//  ProEditX
//
//  One-tap presets: VHS, Anime, etc., with optional AI customization.
//

import Foundation

struct Preset: Identifiable, Codable {
    var id: String
    var name: String
    var layers: [EditLayer]
    var isPremium: Bool

    init(id: String, name: String, layers: [EditLayer], isPremium: Bool = false) {
        self.id = id
        self.name = name
        self.layers = layers
        self.isPremium = isPremium
    }

    /// Built-in presets (no subscription; one-time purchase for premium)
    static let builtIn: [Preset] = [
        Preset(id: "vhs", name: "VHS", layers: [
            EditLayer(toolType: .curves, parameters: EditParameters(shadows: 0.3, midtones: 0.5, highlights: 0.7))
        ], isPremium: false),
        Preset(id: "anime", name: "Anime", layers: [
            EditLayer(toolType: .vividDetails, parameters: EditParameters(sharpenAmount: 0.4, contrast: 0.2, brilliance: 0.3))
        ], isPremium: false),
        Preset(id: "cinematic", name: "Cinematic", layers: [
            EditLayer(toolType: .curves, parameters: EditParameters(shadows: 0.2, midtones: 0.45, highlights: 0.65))
        ], isPremium: false),
        Preset(id: "portrait", name: "Portrait", layers: [
            EditLayer(toolType: .skinSmooth, parameters: EditParameters(skinSmoothIntensity: 0.35)),
            EditLayer(toolType: .vividDetails, parameters: EditParameters(sharpenAmount: 0.15, contrast: 0.1, brilliance: 0.1))
        ], isPremium: false),
        Preset(id: "premium_ai", name: "AI Enhance", layers: [
            EditLayer(toolType: .vividDetails, parameters: EditParameters(sharpenAmount: 0.25, contrast: 0.15, brilliance: 0.2, noiseReduction: 0.2))
        ], isPremium: true)
    ]
}
