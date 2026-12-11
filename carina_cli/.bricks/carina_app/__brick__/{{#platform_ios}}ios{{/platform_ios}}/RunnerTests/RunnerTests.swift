import XCTest

@testable import Runner

/// The app target is hosted by this test bundle, not compiled into it.
///
/// Both assertions fail when `RunnerTests` is wired to build the app's own
/// sources instead of testing the Runner that hosts them: `AppDelegate` would
/// then resolve out of the test bundle, and the registrant Flutter generates
/// into the app target would not be loaded at all. That is the one thing worth
/// asserting before this target has any app code of its own — every later case
/// here is meaningless if the host is wrong.
final class RunnerTests: XCTestCase {
  func testAppDelegateLoadsFromTheRunnerHostBundle() {
    XCTAssertEqual(Bundle(for: AppDelegate.self), Bundle.main)
    XCTAssertNotNil(NSClassFromString("GeneratedPluginRegistrant"))
  }
}
