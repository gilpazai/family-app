import XCTest

final class RoleRoutingTests: XCTestCase {

    let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAdminRoleShowsAdminDashboard() throws {
        app.launchArguments = ["--test-role", "admin"]
        app.launch()

        let adminView = app.otherElements["adminDashboardView"]
        XCTAssertTrue(adminView.waitForExistence(timeout: 5), "Admin dashboard should be visible for admin role")
    }

    func testTeenRoleShowsTeenListView() throws {
        app.launchArguments = ["--test-role", "teen"]
        app.launch()

        let teenView = app.otherElements["teenListView"]
        XCTAssertTrue(teenView.waitForExistence(timeout: 5), "Teen list view should be visible for teen role")
    }

    func testChildRoleShowsChildGridView() throws {
        app.launchArguments = ["--test-role", "child"]
        app.launch()

        let childView = app.otherElements["childGridView"]
        XCTAssertTrue(childView.waitForExistence(timeout: 5), "Child grid view should be visible for child role")
    }
}
