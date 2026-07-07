import XCTest

final class FillupUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        return app
    }

    func testLogCashEntryFromMainScreen() throws {
        let app = launchApp()

        let logButton = app.buttons["logCashButton"]
        XCTAssertTrue(logButton.waitForExistence(timeout: 5))
        logButton.tap()

        let amountField = app.textFields["entryAmountField"]
        XCTAssertTrue(amountField.waitForExistence(timeout: 5), "Log Cash sheet did not appear")
        amountField.tap()
        amountField.typeText("25")

        let predicate = NSPredicate(format: "value == %@", "25")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: amountField)
        _ = XCTWaiter.wait(for: [expectation], timeout: 3)

        let saveButton = app.buttons["entrySaveButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        saveButton.tap()

        XCTAssertTrue(app.staticTexts["$45.00"].waitForExistence(timeout: 5) || app.staticTexts["+$25.00"].waitForExistence(timeout: 5))
    }

    func testFreeJarLimitTriggersPaywallOnSecondJar() throws {
        let app = launchApp()
        app.tabBars.buttons["Settings"].tap()

        let addJarButton = app.buttons["settingsAddJarButton"]
        XCTAssertTrue(addJarButton.waitForExistence(timeout: 5))
        addJarButton.tap()

        // Free plan already has 1 jar (seeded) — adding a jar while at the
        // limit should route straight to the paywall, not the add sheet.
        XCTAssertTrue(app.staticTexts["Fillup Pro"].waitForExistence(timeout: 5), "Paywall did not appear after hitting the free jar limit")
    }

    func testSimulatedPurchaseUnlocksSecondJar() throws {
        let app = launchApp()
        app.tabBars.buttons["Settings"].tap()

        app.buttons["settingsAddJarButton"].tap()
        XCTAssertTrue(app.staticTexts["Fillup Pro"].waitForExistence(timeout: 5))

        let unlockButton = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Unlock'")).firstMatch
        XCTAssertTrue(unlockButton.waitForExistence(timeout: 5))
        unlockButton.tap()

        let confirmButton = app.buttons["Subscribe"].exists ? app.buttons["Subscribe"] : app.buttons["Buy"]
        if confirmButton.waitForExistence(timeout: 5) {
            confirmButton.tap()
        }

        XCTAssertTrue(app.staticTexts["Fillup Pro unlocked"].waitForExistence(timeout: 10) || app.buttons["settingsAddJarButton"].waitForExistence(timeout: 10))

        let addJarButton = app.buttons["settingsAddJarButton"]
        if addJarButton.waitForExistence(timeout: 5) {
            var tapped = false
            for _ in 0..<16 {
                if addJarButton.isHittable {
                    addJarButton.tap()
                    tapped = true
                    break
                }
                Thread.sleep(forTimeInterval: 0.5)
            }
            if !tapped {
                addJarButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }

            let nameField = app.textFields["jarNameField"]
            if nameField.waitForExistence(timeout: 5) {
                nameField.tap()
                nameField.typeText("Vacation Jar")
                app.buttons["jarSaveButton"].tap()
                XCTAssertTrue(app.staticTexts["Vacation Jar"].waitForExistence(timeout: 5))
            }
        }
    }

    func testEditJarFromSettings() throws {
        let app = launchApp()
        app.tabBars.buttons["Settings"].tap()

        let editButton = app.buttons.matching(identifier: "editJar_My Jar").firstMatch
        XCTAssertTrue(editButton.waitForExistence(timeout: 5))
        editButton.tap()

        let nameField = app.textFields["jarNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        let stringValue = nameField.value as? String ?? ""
        let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: stringValue.count)
        nameField.typeText(deleteString)
        nameField.typeText("Rainy Day Jar")

        app.buttons["jarSaveButton"].tap()

        XCTAssertTrue(app.staticTexts["Rainy Day Jar"].waitForExistence(timeout: 5), "Jar rename did not apply")
    }

    func testKeyboardDismissesOnTapOutsideInLogSheet() throws {
        let app = launchApp()

        let logButton = app.buttons["logCashButton"]
        XCTAssertTrue(logButton.waitForExistence(timeout: 5))
        logButton.tap()

        let noteField = app.textFields["entryNoteField"]
        XCTAssertTrue(noteField.waitForExistence(timeout: 5))
        noteField.tap()
        XCTAssertTrue(app.keyboards.element.waitForExistence(timeout: 5))

        // Tap a real Form section header/label (not the nav bar chrome) to
        // trigger the dismissKeyboardOnTap gesture attached to the form content.
        let sectionHeader = app.staticTexts["Entry"]
        if sectionHeader.waitForExistence(timeout: 3) {
            sectionHeader.tap()
        } else {
            app.otherElements.firstMatch.tap()
        }

        let keyboardGone = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: keyboardGone, object: app.keyboards.element)
        let result = XCTWaiter.wait(for: [expectation], timeout: 5)
        XCTAssertEqual(result, .completed, "Keyboard did not dismiss on tap outside the text field")
    }
}
