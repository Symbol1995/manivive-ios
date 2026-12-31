import XCTest
@testable import ManiVive
final class CoreTests: XCTestCase {
    func testPaletteSets() { for p in StudioCatalog.palettes + StudioCatalog.extras { XCTAssertTrue(StudioCatalog.make(p).isValid) } }
    func testFallback() { let s = StudioCatalog.fallback(prompt:"sage almond plaid"); XCTAssertTrue(s.isValid); XCTAssertEqual(s.nails[0].pattern,.plaid); XCTAssertEqual(s.nails[0].shape,.almond) }
    func testColor() { XCTAssertTrue(ColorCode.valid("ABC123")); XCTAssertFalse(ColorCode.valid("xBC123")); XCTAssertFalse(ColorCode.valid("#ABCD1")) }
    func testRoundTrip() throws { let s = StudioCatalog.daily(); XCTAssertEqual(s,try JSONDecoder().decode(NailSet.self,from:JSONEncoder().encode(s))) }
    func testPacing() { var p = AdPacing(); for _ in 0..<3 { XCTAssertFalse(p.recordCompletion()) }; XCTAssertTrue(p.recordCompletion()); p.didPresent(); for _ in 0..<5 { XCTAssertFalse(p.recordCompletion()) }; XCTAssertTrue(p.recordCompletion(now:Date().addingTimeInterval(301))) }
}
