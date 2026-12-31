import XCTest
import StoreKitTest
final class StudioFlowTests: XCTestCase {
    func capture(_ name:String) {
        let shot=XCTAttachment(screenshot:XCUIScreen.main.screenshot())
        shot.name=name
        shot.lifetime = .keepAlways
        add(shot)
    }
    func testCreateSaveAndShareFlow() {
        let app=XCUIApplication()
        app.launchArguments += ["-ad_age_answered","YES","-ad_age_permission","NO"]
        app.launch()
        let skipAds=app.buttons["Continue without ads"]
        if skipAds.waitForExistence(timeout:3) {skipAds.tap()}
        XCTAssertTrue(app.staticTexts["Make it yours."].waitForExistence(timeout:15))
        capture("01-Inspiration")
        let studioTab=app.tabBars.buttons["Studio"]
        XCTAssertTrue(studioTab.waitForExistence(timeout:10));studioTab.tap()
        XCTAssertTrue(app.staticTexts["Your studio"].waitForExistence(timeout:10))
        capture("02-Studio")
        let studioScroll=app.scrollViews.firstMatch
        XCTAssertTrue(studioScroll.waitForExistence(timeout:10))
        studioScroll.swipeUp()
        capture("03-Patterns-and-colors")
        let save=app.buttons["Save design"]
        for _ in 0..<8 {if save.isHittable {break};studioScroll.swipeUp()}
        XCTAssertTrue(save.isHittable);save.tap()
        XCTAssertTrue(app.staticTexts["Your next manicure, already planned."].waitForExistence(timeout:10))
        capture("04-My-designs")
        XCTAssertTrue(app.buttons["Edit"].firstMatch.waitForExistence(timeout:10))
    }

    // All purchase and refund mutations run against Xcode's local StoreKit test session.
    // The test never signs in to an Apple Account, contacts a real purchase endpoint,
    // or authorizes a live payment.
    func testRemoveAdsLocalPurchaseRefundAndRelaunch() throws {
        let config = try XCTUnwrap(Bundle(for: StudioFlowTests.self).url(forResource:"ManiVive",withExtension:"storekit"))
        let session = try SKTestSession(contentsOf:config)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer { session.clearTransactions() }

        let app = XCUIApplication()
        app.launchArguments += ["-ad_age_answered","YES","-ad_age_permission","NO"]
        app.launch()
        let entry = app.buttons["removeAdsEntry"]
        XCTAssertTrue(entry.waitForExistence(timeout:20));entry.tap()
        let purchase = app.buttons["removeAdsPurchase"]
        XCTAssertTrue(purchase.waitForExistence(timeout:30), "Local StoreKit product not loaded")
        let label=purchase.label
        XCTAssertTrue(label.contains("€"), "Expected EUR storefront, got \(label)")
        XCTAssertTrue(label.contains("2,99") || label.contains("2.99"), "Expected local €2.99 price")
        XCTAssertTrue(app.buttons["restoreAdFree"].waitForExistence(timeout:10))
        capture("05-Remove-Ads-IAP-review")

        // Use the local StoreKit test server for purchase creation, rather than tapping
        // a real payment dialog. Transaction.updates must unlock ad-free access.
        try session.buyProduct(productIdentifier:"com.symbol1995.manivive.removeads")
        let active=app.descendants(matching:.any)["adFreeActive"].firstMatch
        XCTAssertTrue(active.waitForExistence(timeout:20), "Verified purchase did not unlock ad-free")
        XCTAssertFalse(purchase.exists)
        capture("06-Ad-free-active")
        app.terminate()
        app.launch()
        XCTAssertTrue(entry.waitForExistence(timeout:20));entry.tap()
        XCTAssertTrue(active.waitForExistence(timeout:20), "Ownership did not persist after relaunch")
        let transaction=try XCTUnwrap(session.allTransactions().first{$0.productIdentifier=="com.symbol1995.manivive.removeads"})
        try session.refundTransaction(identifier:transaction.identifier)
        XCTAssertTrue(purchase.waitForExistence(timeout:20), "Refund did not remove entitlement")
        XCTAssertFalse(active.exists)
        app.terminate()
    }
}
