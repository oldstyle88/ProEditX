//
//  AIRemoveService.swift
//  ProEditX
//
//  Object removal/fill: CoreML model (RemoveObject.mlmodel) or Vercel API for heavy processing.
//

import Foundation
import UIKit
import CoreML
import Vision

enum AIRemoveService {

    /// Remove object using CoreML model if available, else fallback to Vercel API.
    static func removeObject(from image: UIImage?, mask: UIImage?) async -> UIImage? {
        guard let image = image else { return nil }
        if let result = await removeWithCoreML(image: image, mask: mask) {
            return result
        }
        return await removeWithVercelAPI(image: image, mask: mask)
    }

    /// Try CoreML model (RemoveObject.mlmodel) — add the model to the target and uncomment.
    private static func removeWithCoreML(image: UIImage, mask: UIImage?) async -> UIImage? {
        // Uncomment when RemoveObject.mlmodel is added to the project:
        // guard let model = try? VNCoreMLModel(for: RemoveObject(configuration: MLModelConfiguration()).model) else { return nil }
        // let request = VNCoreMLRequest(model: model)
        // ... run request and render result
        return nil
    }

    /// Offload to Vercel Node.js API (e.g. /ai-process with Hugging Face inpainting).
    private static func removeWithVercelAPI(image: UIImage, mask: UIImage?) async -> UIImage? {
        guard let url = URL(string: "https://your-app.vercel.app/api/ai-process"),
              let imageData = image.jpegData(compressionQuality: 0.9) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let base64Image = imageData.base64EncodedString()
        let body: [String: Any] = [
            "image": base64Image,
            "mask": mask.flatMap { $0.jpegData(compressionQuality: 0.8)?.base64EncodedString() } ?? "",
            "action": "remove_object"
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let resultBase64 = json["result"] as? String,
               let resultData = Data(base64Encoded: resultBase64),
               let resultImage = UIImage(data: resultData) {
                return resultImage
            }
        } catch {
            return nil
        }
        return nil
    }
}
