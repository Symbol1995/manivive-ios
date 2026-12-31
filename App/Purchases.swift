import StoreKit
import SwiftUI

@MainActor final class Purchases: ObservableObject {
    static let removeAdsID = "com.symbol1995.manivive.removeads"
    @Published private(set) var product: Product?
    @Published private(set) var adFree = false
    @Published private(set) var entitlementChecked = false
    @Published private(set) var isBusy = false
    @Published private(set) var isLoading = false
    @Published private(set) var status = ""
    // Block ads while we establish ownership, reconcile a transaction or restore.
    var allowsAds: Bool { entitlementChecked && !adFree && !isBusy }
    private var updates: Task<Void, Never>?
    private var refreshGeneration = UUID()

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                guard !Task.isCancelled else { break }
                guard let self else { break }
                switch result {
                case .verified(let transaction) where transaction.productID == Self.removeAdsID:
                    if transaction.productType == .nonConsumable {
                        if transaction.revocationDate != nil {
                            self.adFree = false
                            self.entitlementChecked = false
                        } else {
                            self.adFree = true
                            self.entitlementChecked = true
                        }
                    }
                    await self.refresh()
                    await transaction.finish()
                    if transaction.revocationDate != nil && !self.adFree {
                        self.status = "Your ad-free purchase was refunded or revoked."
                    } else if self.adFree {
                        self.status = "Advertising removed. Enjoy your studio!"
                    }
                case .unverified(let transaction, _) where transaction.productID == Self.removeAdsID:
                    // An unverified purchase never grants an entitlement or permits ads.
                    self.entitlementChecked = false
                    self.status = "Unable to verify your purchase. Try Restore purchases."
                default: break
                }
            }
        }
        Task { [weak self] in
            await self?.refresh()
            await self?.load()
        }
    }

    deinit { updates?.cancel() }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            product = try await Product.products(for: [Self.removeAdsID]).first {
                $0.id == Self.removeAdsID && $0.type == .nonConsumable
            }
        } catch { product = nil }
    }

    func refresh() async {
        let attempt = UUID()
        refreshGeneration = attempt
        entitlementChecked = false
        var owned = false
        var unverified = false
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction) where transaction.productID == Self.removeAdsID:
                if transaction.productType == .nonConsumable && transaction.revocationDate == nil {
                    owned = true
                }
            case .unverified(let transaction, _) where transaction.productID == Self.removeAdsID:
                unverified = true
            default: break
            }
        }
        guard refreshGeneration == attempt, !Task.isCancelled else { return }
        adFree = owned
        entitlementChecked = owned || !unverified
        if unverified && !owned { status = "Unable to verify ownership. Try Restore purchases." }
    }

    func buy() async {
        guard entitlementChecked, !adFree, !isBusy, let product,
              product.id == Self.removeAdsID, product.type == .nonConsumable else { return }
        isBusy = true
        status = ""
        defer { isBusy = false }
        do {
            switch try await product.purchase() {
            case .success(let result):
                switch result {
                case .verified(let transaction)
                    where transaction.productID == Self.removeAdsID && transaction.productType == .nonConsumable:
                    if transaction.revocationDate == nil {
                        adFree = true
                        entitlementChecked = true
                    }
                    await refresh()
                    await transaction.finish()
                    status = adFree ? "Advertising removed. Enjoy your studio!" : "Purchase received. Please restore if it has not appeared."
                default:
                    entitlementChecked = false
                    status = "Unable to verify the purchase. Try Restore purchases."
                }
            case .pending:
                status = "Purchase pending. Access updates automatically when approved."
            case .userCancelled:
                status = ""
            @unknown default:
                status = "Purchase not completed. Please try again."
            }
        } catch {
            status = "Purchase unavailable. Please try again."
        }
    }

    func restore() async {
        guard !isBusy else { return }
        isBusy = true
        status = ""
        defer { isBusy = false }
        do {
            try await AppStore.sync()
            await refresh()
            if entitlementChecked {
                status = adFree ? "Ad-free purchase restored." : "No ad-free purchase found."
            }
        } catch { status = "Unable to restore. Please try again." }
    }
}
