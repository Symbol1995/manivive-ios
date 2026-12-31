import XCTest
import StoreKit
import StoreKitTest
@testable import ManiVive

final class StoreKitTests: XCTestCase {
    @MainActor
    func testLocalNonConsumablePurchaseRestoreAndRefund() async throws {
        let config = try XCTUnwrap(Bundle(for: StoreKitTests.self).url(forResource:"ManiVive",withExtension:"storekit"))
        let session = try SKTestSession(contentsOf:config)
        session.resetToDefaultState()
        session.clearTransactions()
        session.storefront = "DEU"
        session.locale = Locale(identifier:"de_DE")
        session.disableDialogs = true
        defer { session.clearTransactions() }

        let productID = Purchases.removeAdsID
        let result = try await Product.products(for:[productID])
        let product=try XCTUnwrap(result.first)
        XCTAssertEqual(product.id,productID)
        XCTAssertEqual(product.type,.nonConsumable)
        XCTAssertEqual(product.price,Decimal(string:"2.99")!)
        print("StoreKit test product price: \(product.displayPrice)")
        let purchases=Purchases()
        await purchases.refresh()
        XCTAssertFalse(purchases.adFree)

        // StoreKitTest creates a local test transaction only. It never uses live
        // App Store credentials, payment sheets or payment instruments.
        let transaction=try await session.buyProduct(identifier:productID,options:[])
        XCTAssertEqual(transaction.environment,.xcode)
        try await waitForOwnership(purchases,true)
        XCTAssertFalse(purchases.allowsAds)

        // A new entitlement reader (equivalent to a relaunch) must find ownership.
        let newReader=Purchases()
        try await waitForOwnership(newReader,true)
        XCTAssertFalse(newReader.allowsAds)
        await newReader.restore()
        XCTAssertTrue(newReader.adFree,"Restore loses verified ownership")

        let record=try XCTUnwrap(session.allTransactions().first{$0.productIdentifier==productID})
        try session.refundTransaction(identifier:record.identifier)
        try await waitForOwnership(purchases,false)
        try await waitForOwnership(newReader,false)
        XCTAssertFalse(purchases.adFree)
        XCTAssertFalse(newReader.adFree)
    }

    @MainActor private func waitForOwnership(_ purchases:Purchases,_ expected:Bool) async throws {
        for _ in 0..<20 {
            await purchases.refresh()
            if purchases.entitlementChecked && purchases.adFree==expected {return}
            try await Task.sleep(for:.milliseconds(500))
        }
        XCTFail("Verified StoreKit entitlement did not reconcile to \(expected)")
    }
}
