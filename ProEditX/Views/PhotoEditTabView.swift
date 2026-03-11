//
//  PhotoEditTabView.swift
//  ProEditX
//
//  Photo tab: PhotosPicker, preview (Image), toolbar with ToolType, sliders, RAW support.
//

import SwiftUI
import PhotosUI

struct PhotoEditTabView: View {
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var previewImage: UIImage?
    @State private var layers: [EditLayer] = []
    @State private var selectedTool: ToolType?
    @State private var showMasking = false
    @State private var currentMask: UIImage?
    @State private var isApplying = false

    // Slider values (bound to current tool or new layer)
    @State private var skinSmoothIntensity: Double = 0.5
    @State private var sharpenAmount: Double = 0.2
    @State private var contrast: Double = 0.1
    @State private var brilliance: Double = 0.1
    @State private var shadows: Double = 0.5
    @State private var midtones: Double = 0.5
    @State private var highlights: Double = 0.5

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Media picker
                PhotosPicker(
                    selection: $selectedItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Label("Choose Photo", systemImage: "photo.on.rectangle.angled")
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .onChange(of: selectedItem) { _, newValue in
                    Task {
                        await loadImage(from: newValue)
                    }
                }

                // Preview area (supports RAW-rendered image)
                ZStack {
                    if let img = previewImage ?? selectedImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: 400)
                            .background(Color.black.opacity(0.2))
                    } else {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.gray.opacity(0.3))
                            .frame(height: 300)
                            .overlay(Text("No photo selected").foregroundColor(.secondary))
                    }
                    if isApplying {
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(.white)
                    }
                }
                .padding()

                // Toolbar
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(ToolType.allCases.filter { !$0.isVideoOnly }) { tool in
                            Button {
                                selectedTool = selectedTool == tool ? nil : tool
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: tool.systemImage)
                                        .font(.title2)
                                    Text(tool.displayName)
                                        .font(.caption2)
                                }
                                .frame(width: 70, height: 56)
                                .background(selectedTool == tool ? Color.accentColor.opacity(0.3) : Color.gray.opacity(0.15))
                                .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 8)

                // Sliders for selected tool
                if selectedTool != nil {
                    toolSliders
                }

                // Presets
                presetBar

                Spacer(minLength: 0)
            }
            .navigationTitle("Photo")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    if selectedImage != nil {
                        Button("Export") { exportPhoto() }
                    }
                }
            }
            .sheet(isPresented: $showMasking) {
                MaskingView(maskImage: $currentMask, isActive: $showMasking, sourceImage: selectedImage) { mask in
                    currentMask = mask
                    showMasking = false
                }
            }
        }
        .onChange(of: selectedImage) { _, _ in
            Task { await refreshPreview() }
        }
        .onChange(of: layers) { _, _ in
            Task { await refreshPreview() }
        }
    }

    private var toolSliders: some View {
        Group {
            switch selectedTool {
            case .skinSmooth:
                Slider(value: $skinSmoothIntensity, in: 0...1)
                    .onChange(of: skinSmoothIntensity) { _, _ in upsertLayer(.skinSmooth) }
                Text("Intensity: \(Int(skinSmoothIntensity * 100))%")
            case .vividDetails:
                Slider(value: $sharpenAmount, in: 0...1).onChange(of: sharpenAmount) { _, _ in upsertLayer(.vividDetails) }
                Slider(value: $contrast, in: 0...1).onChange(of: contrast) { _, _ in upsertLayer(.vividDetails) }
                Slider(value: $brilliance, in: 0...1).onChange(of: brilliance) { _, _ in upsertLayer(.vividDetails) }
            case .curves:
                Slider(value: $shadows, in: 0...1).onChange(of: shadows) { _, _ in upsertLayer(.curves) }
                Slider(value: $midtones, in: 0...1).onChange(of: midtones) { _, _ in upsertLayer(.curves) }
                Slider(value: $highlights, in: 0...1).onChange(of: highlights) { _, _ in upsertLayer(.curves) }
            case .mask:
                Button("Draw mask") { showMasking = true }
            case .aiRemove:
                Button("Remove object (AI)") { runAIRemove() }
            default:
                EmptyView()
            }
        }
        .padding(.horizontal)
    }

    private var presetBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Preset.builtIn) { preset in
                    Button(preset.name) {
                        applyPreset(preset)
                    }
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(8)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
    }

    private func loadImage(from item: PhotosPickerItem?) async {
        guard let item = item else {
            selectedImage = nil
            previewImage = nil
            return
        }
        do {
            if let data = try await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                await MainActor.run {
                    selectedImage = img
                    previewImage = img
                }
            }
        } catch {
            await MainActor.run { selectedImage = nil }
        }
    }

    private func upsertLayer(_ tool: ToolType) {
        let params: EditParameters
        switch tool {
        case .skinSmooth:
            params = EditParameters(skinSmoothIntensity: skinSmoothIntensity)
        case .vividDetails:
            params = EditParameters(sharpenAmount: sharpenAmount, contrast: contrast, brilliance: brilliance)
        case .curves:
            params = EditParameters(shadows: shadows, midtones: midtones, highlights: highlights)
        default:
            params = .empty
        }
        if let idx = layers.firstIndex(where: { $0.toolType == tool }) {
            layers[idx].parameters = params
        } else {
            layers.append(EditLayer(toolType: tool, parameters: params, maskIdentifier: nil))
        }
    }

    private func applyPreset(_ preset: Preset) {
        layers = preset.layers
        if let first = preset.layers.first {
            switch first.toolType {
            case .skinSmooth:
                skinSmoothIntensity = first.parameters.skinSmoothIntensity ?? 0.5
            case .vividDetails:
                sharpenAmount = first.parameters.sharpenAmount ?? 0.2
                contrast = first.parameters.contrast ?? 0.1
                brilliance = first.parameters.brilliance ?? 0.1
            case .curves:
                shadows = first.parameters.shadows ?? 0.5
                midtones = first.parameters.midtones ?? 0.5
                highlights = first.parameters.highlights ?? 0.5
            default:
                break
            }
        }
    }

    private func refreshPreview() async {
        guard let source = selectedImage else {
            await MainActor.run { previewImage = nil }
            return
        }
        await MainActor.run { isApplying = true }
        let maskProvider: (String) -> UIImage? = { _ in self.currentMask }
        let result = await LayerStackService.applyAllLayers(to: source, layers: layers, maskProvider: maskProvider)
        await MainActor.run {
            previewImage = result ?? source
            isApplying = false
        }
    }

    private func runAIRemove() {
        Task {
            await MainActor.run { isApplying = true }
            let result = await AIRemoveService.removeObject(from: selectedImage, mask: currentMask)
            await MainActor.run {
                if let img = result {
                    selectedImage = img
                    previewImage = img
                }
                isApplying = false
            }
        }
    }

    private func exportPhoto() {
        guard let img = previewImage ?? selectedImage else { return }
        UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
    }
}

#Preview {
    PhotoEditTabView()
}
