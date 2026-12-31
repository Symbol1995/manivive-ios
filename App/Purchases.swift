import StoreKit
import SwiftUI
@MainActor final class Purchases: ObservableObject {
    static let ids = ["com.symbol1995.manivive.pro.monthly","com.symbol1995.manivive.pro.yearly"]
    @Published var products:[Product] = []
    @Published var pro=false
    @Published var status=""
    private var updates:Task<Void,Never>?
    init() { updates=Task { for await result in Transaction.updates { if case .verified(let transaction)=result { await transaction.finish();await refresh() } } };Task { await load();await refresh() } }
    func load() async { do { products=try await Product.products(for:Self.ids).sorted{$0.price<$1.price} } catch { status="Subscriptions unavailable." } }
    func refresh() async {
        var active=false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t)=result,Self.ids.contains(t.productID),t.revocationDate==nil { active=true }
        }
        pro=active
    }
    func buy(_ p:Product) async {
        do { if case .success(let result)=try await p.purchase(),case .verified(let t)=result { await t.finish();await refresh() } } catch { status="Purchase unavailable. Please try again." }
    }
    func restore() async { do { try await AppStore.sync();await refresh();status=pro ? "Subscription restored." : "No active subscription found." } catch { status="Unable to restore." } }
}
