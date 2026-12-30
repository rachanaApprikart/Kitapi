//
//  UIView extension.swift
//  Kitapi
//
//  Created by Suneel on 30/03/26.
//

import Foundation
import UIKit

/// UIKit resizes the backing gradient layer whenever Auto Layout resizes this view.
private final class GradientBackgroundView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }
}

extension UIView {
    func setGradientBackground() {
        configureGradientBackground(
            colors: [.gradientColor1, .gradientColor2, .gradientColor3],
            locations: [0.0, 0.5, 1.0],
            endPoint: CGPoint(x: 0.5, y: 1.0)
        )
    }
    
    func setGradientBackgroundForHeader() {
        configureGradientBackground(
            colors: [.pinkPrimaryColor, UIColor(red: 1, green: 204/255.0, blue: 129/255.0, alpha: 1)],
            locations: [0.0, 1.0],
            endPoint: CGPoint(x: 1.0, y: 0.5)
        )
    }

    private func configureGradientBackground(colors: [UIColor], locations: [NSNumber], endPoint: CGPoint) {
        let background: GradientBackgroundView
        if let existing = subviews.first(where: { $0 is GradientBackgroundView }) as? GradientBackgroundView {
            background = existing
            sendSubviewToBack(background)
        } else {
            background = GradientBackgroundView(frame: bounds)
            background.translatesAutoresizingMaskIntoConstraints = false
            background.isUserInteractionEnabled = false
            background.accessibilityElementsHidden = true
            insertSubview(background, at: 0)
            // Use the full bounds, not the safe area, to cover all screen edges.
            NSLayoutConstraint.activate([
                background.leadingAnchor.constraint(equalTo: leadingAnchor),
                background.trailingAnchor.constraint(equalTo: trailingAnchor),
                background.topAnchor.constraint(equalTo: topAnchor),
                background.bottomAnchor.constraint(equalTo: bottomAnchor)
            ])
        }

        guard let gradientLayer = background.layer as? CAGradientLayer else { return }
        gradientLayer.colors = colors.map(\.cgColor)
        gradientLayer.locations = locations
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.5)
        gradientLayer.endPoint = endPoint
    }
   
    func createDashedCircle(
        center: CGPoint,
        radius: CGFloat,
        color: UIColor,
        strokeLength: NSNumber,
        gapLength: NSNumber,
        lineWidth: CGFloat
    ) {
        self.removeDashedCircle()
        let shapeLayer = CAShapeLayer()
        shapeLayer.name = "DashedCircleLayer"     // <- the missing piece
        shapeLayer.strokeColor = color.cgColor
        shapeLayer.fillColor = UIColor.clear.cgColor
//        shapeLayer.lineWidth = lineWidth
//        shapeLayer.lineDashPattern = [strokeLength, gapLength]
        shapeLayer.lineCap = .round
        shapeLayer.lineWidth = 2
        shapeLayer.lineDashPattern = [4, 5]
        
        let circularPath = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: 0,
            endAngle: .pi * 2,
            clockwise: true
        )

        shapeLayer.path = circularPath.cgPath
        layer.addSublayer(shapeLayer)
    }
    
    func removeDashedCircle() {
        layer.sublayers?
            .filter { $0.name == "DashedCircleLayer" }
            .forEach { $0.removeFromSuperlayer() }
    }
}
