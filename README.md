# ProEditX

Professional photo and video editor for iOS — non-destructive editing, AI tools, cloud sync, and high performance. Built with SwiftUI, Core Image, AVFoundation, Vision, and optional ARKit.

## Features

- **Non-destructive editing**: Layer stack (`[EditLayer]`) with `applyAllLayers` for preview and export
- **Unified UI**: TabView with Photo, Video, and Cloud tabs; PhotosPicker for media; shared toolbar (Mask, Curves, AI Remove, Skin Smooth, Vivid Details, Multi-Track)
- **RAW & 4K**: Supports RAW-rendered photos and 4K video
- **Skin smoothing**: Vision-based person/face segmentation mask + high-pass smoothing (Gaussian Blur + blend), intensity 0–1
- **Vivid details**: Unsharp Mask, ColorControls (contrast/brilliance), SharpenLuminance, optional noise reduction; selective via mask
- **Masking**: Manual draw + AI auto-mask (Vision person segmentation); integrates with other tools
- **AI generative**: Object removal via CoreML (`RemoveObject.mlmodel`) or Vercel API (`/ai-process`)
- **Video**: Multi-track (AVMutableComposition), beauty tools frame-by-frame, chroma key (CIChromaKey), export with AVAssetExportSession
- **Cloud**: Supabase auth + project sync (JSON layers/presets); CloudProjectsView to list/load
- **Performance**: Metal CIContext, async previews; ARKit for live camera effects
- **Monetization**: Free base; optional one-time premium (StoreKit 2), no subscription

## Requirements

- Xcode 15+
- iOS 17+
- iPhone (optimized for 2026 hardware)

## Project structure

```
ProEditX/
├── ProEditX.xcodeproj
└── ProEditX/
    ├── ProEditXApp.swift
    ├── ContentView.swift
    ├── Info.plist
    ├── Assets.xcassets/
    ├── Models/
    │   ├── ToolType.swift
    │   ├── EditLayer.swift
    │   └── Preset.swift
    ├── Views/
    │   ├── PhotoEditTabView.swift
    │   ├── VideoEditTabView.swift
    │   ├── CloudProjectsView.swift
    │   ├── MaskingView.swift
    │   └── LiveCameraView.swift
    ├── Tools/
    │   └── BeautyTools.swift
    └── Services/
        ├── CIContextManager.swift
        ├── LayerStackService.swift
        ├── VideoProcessor.swift
        ├── AIRemoveService.swift
        ├── SupabaseAuthService.swift
        └── IAPManager.swift
```

## Setup

1. Open `ProEditX.xcodeproj` in Xcode.
2. Select your team under Signing & Capabilities.
3. Add a 1024×1024 App Icon to `Assets.xcassets/AppIcon.appiconset` (required for App Store).
4. **Supabase**: Add [Supabase Swift SDK](https://github.com/supabase/supabase-swift) via SPM and set `SUPABASE_URL` / `SUPABASE_ANON_KEY`; implement `SupabaseAuthService` with real client.
5. **Vercel AI**: Deploy a Node.js API at `https://your-app.vercel.app/api/ai-process` that accepts `{ image, mask, action }` and returns `{ result: base64Image }`; set the URL in `AIRemoveService`.
6. **CoreML**: Optionally add `RemoveObject.mlmodel` and uncomment the CoreML path in `AIRemoveService`.
7. **IAP**: Create an in-app product `com.proeditx.premium` in App Store Connect and enable StoreKit in the project.

## Permissions (Info.plist)

- Camera, Photo Library (read/add), Microphone, Apple Music — all described in Info.plist.

## App Store

- **Display name**: ProEditX
- **Description**: Pro photo & video editor with non-destructive layers, AI tools, and cloud sync. Edit RAW and 4K, smooth skin, sharpen details, remove objects, and export without losing quality.
- **Keywords**: photo editor, video editor, RAW, 4K, AI, layers, presets, cloud
- **Category**: Photo & Video

## License

Proprietary. All rights reserved.
