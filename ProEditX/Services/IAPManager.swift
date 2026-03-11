//
//  IAPManager.swift
//  ProEditX
//
//  In-app purchases: free base, optional premium (one-time, no subscription like Prequel).
//

import Foundation
import StoreKit

@MainActor
final class IAPManager: ObservableObject {
    static let shared = IAPManager()

    @Published var isPremiumUnlocked = false
    @Published var products: [Product] = []
    @Published var errorMessage: String?

    private let premiumProductId = "com.proeditx.premium"
    private var updateListener: Task<Void, Error>?

    private init() {
        updateListener = listenForTransactions()
        Task {
            await loadProducts()
            await updatePurchaseState()
        }
    }

    func loadProducts() async {
        do {
            products = try await Product.products(for: [premiumProductId])
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func purchasePremium() async throws {
        guard let product = products.first(where: { $0.id == premiumProductId }) else {
            throw NSError(domain: "IAP", code: 0, userInfo: [NSLocalizedDescriptionKey: "Product not found"])
        }
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
            await updatePurchaseState()
        case .userCancelled:
            break
        case .pending:
            break
        @unknown default:
            break
        }
    }

    func restorePurchases() async {
        try? await AppStore.sync()
        await updatePurchaseState()
    }

    private func updatePurchaseState() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, tx.productID == premiumProductId {
                isPremiumUnlocked = true
                return
            }
        }
        isPremiumUnlocked = false
    }

    private func listenForTransactions() -> Task<Void, Error> {
        Task.detached {
            for await result in Transaction.updates {
                if case .verified(let tx) = result {
                    await tx.finish()
                    await self.updatePurchaseState()
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified: throw NSError(domain: "IAP", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unverified transaction"])
        case .verified(let t): return t
        }
    }
}
