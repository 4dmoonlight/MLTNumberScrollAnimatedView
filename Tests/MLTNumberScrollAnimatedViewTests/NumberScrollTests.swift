import XCTest
import UIKit
@testable import MLTNumberScrollAnimatedView

final class NumberScrollTests: XCTestCase {
    func testPlacesAndSeparatorsAreReused() {
        XCTAssertEqual(matchingSlots(from: Array("¥99.50"), to: Array("¥100.50")),
                       [0, nil, 1, 2, 3, 4, 5])
        XCTAssertEqual(matchingSlots(from: Array("1,234.56"), to: Array("2,345.67")),
                       [0, 1, 2, 3, 4, 5, 6, 7])
        XCTAssertEqual(matchingSlots(from: Array("11"), to: Array("111")), [nil, 0, 1])
        XCTAssertEqual(matchingSlots(from: Array("88"), to: Array("8")), [1])
        XCTAssertEqual(matchingSlots(from: Array("1"), to: Array("★")), [nil])
    }

    func testDecimalScriptsAndNonDecimalCharacters() {
        XCTAssertEqual(DecimalGlyph("٨")?.value, 8)
        XCTAssertEqual(DecimalGlyph("８")?.value, 8)
        XCTAssertEqual(DecimalGlyph("𝟠")?.value, 8)
        XCTAssertNil(DecimalGlyph("Ⅷ"))
        XCTAssertNil(DecimalGlyph("²"))
        XCTAssertNil(DecimalGlyph("1️⃣"))
        XCTAssertEqual(matchingSlots(from: Array("٩٩"), to: Array("١٠٠")), [nil, 0, 1])
        XCTAssertEqual(matchingSlots(from: Array("9"), to: Array("٩")), [nil])
    }

    @MainActor
    func testOffWindowUpdatesReuseWheelsAndDoNotCreateSubviews() {
        let view = makeView()
        var completions = 0
        view.setValue("99") { completions += 1 }
        let original = wheels(in: view)
        XCTAssertEqual(original.count, 2)
        guard original.count == 2 else { return }
        XCTAssertTrue(view.subviews.isEmpty)
        XCTAssertTrue(original[0].masksToBounds)

        let initialWidth = view.intrinsicContentSize.width
        view.setValue("100") { completions += 1 }
        let updated = wheels(in: view)
        XCTAssertEqual(completions, 2)
        XCTAssertEqual(updated.count, 3)
        XCTAssertTrue(updated.contains { $0 === original[0] })
        XCTAssertTrue(updated.contains { $0 === original[1] })
        XCTAssertEqual(original[1].sublayers?.first?.position.y, 0)
        XCTAssertGreaterThan(view.intrinsicContentSize.width, initialWidth)
        XCTAssertEqual(view.accessibilityLabel, "100")
        XCTAssertTrue(view.isAccessibilityElement)
    }

    @MainActor
    func testPreLayoutValueClearAndSameValueCompletion() {
        let view = makeView()
        var completions = 0
        view.setValue("−١٢٫٣", animated: false) { completions += 1 }
        XCTAssertEqual(wheels(in: view).count, 5)
        XCTAssertGreaterThan(view.intrinsicContentSize.height, 0)
        view.setValue("−١٢٫٣") { XCTFail("Same value is a no-op") }
        view.setValue(nil) { completions += 1 }
        XCTAssertEqual(completions, 2)
        XCTAssertTrue(wheels(in: view).isEmpty)
        XCTAssertEqual(view.intrinsicContentSize, .zero)
        XCTAssertFalse(view.isAccessibilityElement)
        XCTAssertNil(view.accessibilityLabel)
    }

    @MainActor
    func testAnimatedUpdateAndInterruption() {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 240))
        let host = UIViewController()
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        let view = makeView()
        view.frame = CGRect(x: 24, y: 30, width: 250, height: 60)
        host.view.addSubview(view)
        view.setValue("13", animated: false)
        view.layoutIfNeeded()

        let strip = wheels(in: view).first?.sublayers?.first
        view.setValue("92") { XCTFail("Superseded animation must not complete") }
        XCTAssertNotNil(strip?.animation(forKey: "position.y"))
        let finished = expectation(description: "Most recent animation completed")
        view.setValue("84") { finished.fulfill() }
        wait(for: [finished], timeout: 3)
        XCTAssertEqual(view.accessibilityLabel, "84")
        XCTAssertEqual(wheels(in: view).count, 2)
        XCTAssertNil(strip?.animation(forKey: "position.y"))
    }

    @MainActor
    private func makeView() -> MLTNumberScrollAnimatedView {
        MLTNumberScrollAnimatedView(font: .monospacedDigitSystemFont(ofSize: 28, weight: .regular),
                                    textColor: .black)
    }

    @MainActor
    private func wheels(in view: MLTNumberScrollAnimatedView) -> [CALayer] {
        view.layer.sublayers?.first?.sublayers ?? []
    }
}
