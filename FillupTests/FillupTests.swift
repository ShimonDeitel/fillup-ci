import XCTest
@testable import Fillup

final class FillupTests: XCTestCase {
    func testProgressZeroForEmptyJar() {
        let jar = Jar(name: "Test", goalAmount: 100)
        XCTAssertEqual(jar.balance, 0, accuracy: 0.01)
        XCTAssertEqual(jar.progress, 0, accuracy: 0.01)
        XCTAssertFalse(jar.isFull)
    }

    func testBalanceSumsDepositsAndWithdrawals() {
        var jar = Jar(name: "Test", goalAmount: 100)
        jar.entries = [
            JarEntry(amount: 40),
            JarEntry(amount: 20),
            JarEntry(amount: -10)
        ]
        XCTAssertEqual(jar.balance, 50, accuracy: 0.01)
        XCTAssertEqual(jar.progress, 0.5, accuracy: 0.01)
    }

    func testJarBecomesFullAtGoal() {
        var jar = Jar(name: "Test", goalAmount: 100)
        jar.entries = [JarEntry(amount: 100)]
        XCTAssertTrue(jar.isFull)
        XCTAssertEqual(jar.progress, 1.0, accuracy: 0.01)
        XCTAssertEqual(jar.remaining, 0, accuracy: 0.01)
    }

    func testProgressClampsAtOneWhenOverGoal() {
        var jar = Jar(name: "Test", goalAmount: 100)
        jar.entries = [JarEntry(amount: 150)]
        XCTAssertEqual(jar.progress, 1.0, accuracy: 0.01)
        XCTAssertTrue(jar.isFull)
    }

    func testRemainingReflectsGoalMinusBalance() {
        var jar = Jar(name: "Test", goalAmount: 100)
        jar.entries = [JarEntry(amount: 30)]
        XCTAssertEqual(jar.remaining, 70, accuracy: 0.01)
    }

    func testProjectedDaysUntilFullNilWhenNoDepositHistory() {
        let jar = Jar(name: "Test", goalAmount: 100)
        XCTAssertNil(jar.projectedDaysUntilFull)
    }

    func testProjectedDaysUntilFullNilWhenAlreadyFull() {
        var jar = Jar(name: "Test", goalAmount: 100)
        jar.entries = [JarEntry(amount: 100, date: Calendar.current.date(byAdding: .day, value: -10, to: Date())!)]
        XCTAssertNil(jar.projectedDaysUntilFull)
    }

    func testProjectedDaysUntilFullEstimatesFromPace() {
        var jar = Jar(name: "Test", goalAmount: 100)
        jar.entries = [JarEntry(amount: 50, date: Calendar.current.date(byAdding: .day, value: -10, to: Date())!)]
        // Pace ~= 5/day, remaining 50 -> ~10 days.
        let days = jar.projectedDaysUntilFull
        XCTAssertNotNil(days)
        XCTAssertGreaterThan(days ?? 0, 0)
    }

    @MainActor
    func testStoreAddJarRespectsFreeLimit() {
        let store = Store()
        for jar in store.jars { store.deleteJar(jar.id) }
        XCTAssertTrue(store.addJar(name: "Jar One", style: .coinJar, goalAmount: 100, isPro: false))
        XCTAssertFalse(store.addJar(name: "Jar Two", style: .coinJar, goalAmount: 100, isPro: false))
        XCTAssertTrue(store.addJar(name: "Jar Two", style: .coinJar, goalAmount: 100, isPro: true))
    }

    @MainActor
    func testStoreAddEntryRespectsFreeHistoryLimit() {
        let store = Store()
        for jar in store.jars { store.deleteJar(jar.id) }
        store.addJar(name: "Jar", style: .coinJar, goalAmount: 1000, isPro: false)
        let jarID = store.jars[0].id
        for i in 0..<Store.freeHistoryLimit {
            let ok = store.addEntry(to: jarID, amount: 1, date: Date(), note: "e\(i)", isPro: false)
            XCTAssertTrue(ok)
        }
        let blocked = store.addEntry(to: jarID, amount: 1, date: Date(), note: "overflow", isPro: false)
        XCTAssertFalse(blocked)
        let allowed = store.addEntry(to: jarID, amount: 1, date: Date(), note: "overflow-pro", isPro: true)
        XCTAssertTrue(allowed)
    }

    @MainActor
    func testDeleteEntryRemovesFromJar() {
        let store = Store()
        for jar in store.jars { store.deleteJar(jar.id) }
        store.addJar(name: "Jar", style: .coinJar, goalAmount: 100, isPro: false)
        let jarID = store.jars[0].id
        store.addEntry(to: jarID, amount: 20, date: Date(), note: "note", isPro: false)
        let entryID = store.jars[0].entries[0].id
        store.deleteEntry(entryID, from: jarID)
        XCTAssertTrue(store.jars[0].entries.isEmpty)
    }

    func testFillColorInterpolatesAcrossRange() {
        let low = FUTheme.fillColor(progress: 0)
        let mid = FUTheme.fillColor(progress: 0.5)
        let full = FUTheme.fillColor(progress: 1.0)
        XCTAssertNotEqual(low, full)
        XCTAssertNotEqual(low, mid)
    }
}
