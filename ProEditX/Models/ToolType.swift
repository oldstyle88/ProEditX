//
//  ToolType.swift
//  ProEditX
//
//  Tool types for photo/video editing toolbar (mask, curves, AI remove, etc.).
//

import Foundation

enum ToolType: String, CaseIterable, Identifiable, Codable {
    case mask
    case curves
    case aiRemove
    case skinSmooth
    case vividDetails
    case multiTrack

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mask: return "Mask"
        case .curves: return "Curves"
        case .aiRemove: return "AI Remove"
        case .skinSmooth: return "Skin Smooth"
        case .vividDetails: return "Vivid Details"
        case .multiTrack: return "Multi-Track"
        }
    }

    var systemImage: String {
        switch self {
        case .mask: return "circle.dashed"
        case .curves: return "chart.xyaxis.line"
        case .aiRemove: return "wand.and.stars"
        case .skinSmooth: return "face.smiling"
        case .vividDetails: return "sparkles"
        case .multiTrack: return "rectangle.stack"
        }
    }

    /// Only relevant for video
    var isVideoOnly: Bool { self == .multiTrack }
}
