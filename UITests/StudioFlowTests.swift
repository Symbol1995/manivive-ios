import XCTest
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
}
