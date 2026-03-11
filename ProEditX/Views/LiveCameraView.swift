//
//  LiveCameraView.swift
//  ProEditX
//
//  ARKit live camera preview for real-time effects (optional).
//

import SwiftUI
import ARKit
import AVFoundation
import SceneKit

#if canImport(ARKit)
struct LiveCameraView: View {
    @State private var isRunning = false
    var body: some View {
        ZStack {
            ARKitCameraRepresentable(isRunning: $isRunning)
                .ignoresSafeArea()
            VStack {
                Spacer()
                Button(isRunning ? "Stop" : "Start") {
                    isRunning.toggle()
                }
                .padding()
            }
        }
    }
}

struct ARKitCameraRepresentable: UIViewControllerRepresentable {
    @Binding var isRunning: Bool

    func makeUIViewController(context: Context) -> ARKitCameraViewController {
        ARKitCameraViewController()
    }

    func updateUIViewController(_ vc: ARKitCameraViewController, context: Context) {
        if isRunning {
            vc.startSession()
        } else {
            vc.pauseSession()
        }
    }
}

final class ARKitCameraViewController: UIViewController, ARSessionDelegate {
    private var arView: ARSCNView!
    private var session: ARSession { arView.session }

    override func viewDidLoad() {
        super.viewDidLoad()
        arView = ARSCNView(frame: view.bounds)
        arView.session.delegate = self
        arView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(arView)
    }

    func startSession() {
        let config = ARWorldTrackingConfiguration()
        session.run(config)
    }

    func pauseSession() {
        session.pause()
    }

    func session(_ session: ARSession, didFailWithError error: Error) {}
    func sessionWasInterrupted(_ session: ARSession) {}
    func sessionInterruptionEnded(_ session: ARSession) {}
}
#else
struct LiveCameraView: View {
    var body: some View {
        Text("ARKit not available on this device")
    }
}
#endif
