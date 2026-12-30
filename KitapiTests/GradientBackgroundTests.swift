import XCTest
import UIKit
@testable import Kitapi

@MainActor
final class GradientBackgroundTests: XCTestCase {
    func testLoginBackgroundCoversEntireScreenAfterStoryboardResizes() throws {
        let controller = try XCTUnwrap(VCManager.openLoginVC())
        controller.loadViewIfNeeded()
        let container = try XCTUnwrap(controller.appBGView)
        let background = try XCTUnwrap(container.subviews.first(where: { $0.layer is CAGradientLayer }))

        for size in [CGSize(width: 393, height: 852), CGSize(width: 440, height: 956)] {
            controller.view.frame = CGRect(origin: .zero, size: size)
            controller.view.setNeedsLayout()
            controller.view.layoutIfNeeded()
            XCTAssertEqual(container.frame, controller.view.bounds)
            XCTAssertEqual(background.frame, container.bounds)
            XCTAssertEqual(background.layer.bounds.size, size)
        }
    }

    func testGradientFillsBoundsAfterInitialLayoutAndResizing() throws {
        let view = UIView(frame: .zero)
        view.setGradientBackground()
        let background = try XCTUnwrap(view.subviews.first)

        for size in [CGSize(width: 393, height: 852), CGSize(width: 440, height: 956), CGSize(width: 852, height: 393)] {
            view.frame.size = size
            view.setNeedsLayout()
            view.layoutIfNeeded()
            XCTAssertEqual(background.frame, view.bounds)
            XCTAssertEqual(background.layer.bounds.size, size)
        }
    }

    func testRepeatedConfigurationReusesGradientBehindControls() throws {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        let button = UIButton()
        view.addSubview(button)
        view.setGradientBackground()
        let background = try XCTUnwrap(view.subviews.first)
        view.setGradientBackground()
        view.setGradientBackgroundForHeader()

        XCTAssertEqual(view.subviews.count, 2)
        XCTAssertTrue(view.subviews.first === background)
        XCTAssertTrue(view.subviews.last === button)
        XCTAssertFalse(background.isUserInteractionEnabled)
        XCTAssertTrue(background.accessibilityElementsHidden)
    }

    func testAppGradientPreservesPaletteAndDirection() throws {
        let view = UIView()
        view.setGradientBackground()
        let gradient = try XCTUnwrap(view.subviews.first?.layer as? CAGradientLayer)

        XCTAssertEqual(gradient.colors as? [CGColor], [UIColor.gradientColor1.cgColor, UIColor.gradientColor2.cgColor, UIColor.gradientColor3.cgColor])
        XCTAssertEqual(gradient.locations, [0.0, 0.5, 1.0])
        XCTAssertEqual(gradient.startPoint, CGPoint(x: 0, y: 0.5))
        XCTAssertEqual(gradient.endPoint, CGPoint(x: 0.5, y: 1))
    }

    func testHeaderGradientAlsoResizesWithItsView() throws {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 44))
        view.setGradientBackgroundForHeader()
        view.frame.size = CGSize(width: 440, height: 120)
        view.layoutIfNeeded()
        let background = try XCTUnwrap(view.subviews.first)
        let gradient = try XCTUnwrap(background.layer as? CAGradientLayer)

        XCTAssertEqual(background.frame, view.bounds)
        XCTAssertEqual(gradient.colors?.count, 2)
        XCTAssertEqual(gradient.endPoint, CGPoint(x: 1, y: 0.5))
    }
}
