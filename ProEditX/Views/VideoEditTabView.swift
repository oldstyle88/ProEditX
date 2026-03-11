//
//  VideoEditTabView.swift
//  ProEditX
//
//  Video tab: PhotosPicker for video, VideoPlayer preview, toolbar, timeline, export.
//

import SwiftUI
import PhotosUI
import AVKit

struct VideoEditTabView: View {
    @State private var selectedItem: PhotosPickerItem?
    @State private var videoURL: URL?
    @State private var layers: [EditLayer] = []
    @State private var selectedTool: ToolType?
    @State private var isExporting = false
    @State private var exportProgress: Double = 0

    @State private var skinSmoothIntensity: Double = 0.5
    @State private var sharpenAmount: Double = 0.2
    @State private var contrast: Double = 0.1
    @State private var brilliance: Double = 0.1

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PhotosPicker(
                    selection: $selectedItem,
                    matching: .videos,
                    photoLibrary: .shared()
                ) {
                    Label("Choose Video", systemImage: "video.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .onChange(of: selectedItem) { _, newValue in
                    Task { await loadVideo(from: newValue) }
                }

                // Preview: VideoPlayer (4K supported)
                if let url = videoURL {
                    VideoPlayer(player: AVPlayer(url: url))
                        .frame(height: 320)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding()
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 320)
                        .overlay(Text("No video selected").foregroundColor(.secondary))
                        .padding()
                }

                // Toolbar (include multiTrack for video)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(ToolType.allCases) { tool in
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

                if selectedTool == .skinSmooth {
                    Slider(value: $skinSmoothIntensity, in: 0...1)
                    Text("Skin: \(Int(skinSmoothIntensity * 100))%")
                }
                if selectedTool == .vividDetails {
                    Slider(value: $sharpenAmount, in: 0...1)
                    Slider(value: $contrast, in: 0...1)
                    Slider(value: $brilliance, in: 0...1)
                }

                if selectedTool == .skinSmooth || selectedTool == .vividDetails {
                    Button("Apply to video") {
                        applyBeautyToVideo()
                    }
                    .padding(.top, 4)
                }

                Spacer(minLength: 0)

                if isExporting {
                    ProgressView("Exporting…", value: exportProgress, total: 1)
                        .padding()
                }

                if videoURL != nil {
                    Button("Export video") {
                        exportVideo()
                    }
                    .padding()
                }
            }
            .navigationTitle("Video")
        }
    }

    private func loadVideo(from item: PhotosPickerItem?) async {
        guard let item = item else {
            videoURL = nil
            return
        }
        do {
            if let movie = try await item.loadTransferable(type: VideoTransferable.self) {
                await MainActor.run { videoURL = movie.url }
            }
        } catch {
            await MainActor.run { videoURL = nil }
        }
    }

    private func applyBeautyToVideo() {
        guard let url = videoURL else { return }
        Task {
            let processor = VideoProcessor()
            let params = VideoProcessor.BeautyParams(
                skinSmoothIntensity: skinSmoothIntensity,
                sharpenAmount: sharpenAmount,
                contrast: contrast,
                brilliance: brilliance
            )
            if let outputURL = await processor.applyBeauty(to: url, params: params) {
                await MainActor.run { videoURL = outputURL }
            }
        }
    }

    private func exportVideo() {
        guard let url = videoURL else { return }
        isExporting = true
        Task {
            let processor = VideoProcessor()
            let exported = await processor.exportToPhotoLibrary(url, progress: { p in
                Task { @MainActor in exportProgress = p }
            })
            if !exported {
                await MainActor.run { exportProgress = 0 }
            }
            await MainActor.run { isExporting = false }
        }
    }
}

private struct VideoTransferable: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { transferable in
            SentTransferredFile(transferable.url)
        } importing: { received in
            let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mov")
            try FileManager.default.copyItem(at: received.file, to: temp)
            return Self(url: temp)
        }
    }
}

#Preview {
    VideoEditTabView()
}
