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
        if app.buttons["Continue without ads"].exists {app.buttons["Continue without ads"].tap()}
        XCTAssertTrue(app.staticTexts["Make it yours."].waitForExistence(timeout:15))
        capture("01-Inspiration")
        app.tabBars.buttons["Studio"].tap()
        XCTAssertTrue(app.staticTexts["Your studio"].waitForExistence(timeout:10))
        capture("02-Studio")
        app.swipeUp()
        capture("03-Patterns-and-colors")
        let save=app.buttons["Save design"]
        for _ in 0..<4 {if save.isHittable {break};app.swipeUp()}
        XCTAssertTrue(save.exists);save.tap()
        XCTAssertTrue(app.staticTexts["My designs"].waitForExistence(timeout:10))
        capture("04-My-designs")
        XCTAssertTrue(app.buttons["Edit"].firstMatch.exists)
    }
}
