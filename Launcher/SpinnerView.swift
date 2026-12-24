//
//  SpinnerView.swift
//  iTerm2SharedARC
//
//  A turning arc for a busy tab. NSProgressIndicator’s gray spokes are easy to
//  miss at this size. Core Animation turns the arc, so a bar full of busy tabs
//  costs this process nothing per frame.
//

import AppKit

@objc(iTermSpinnerView)
final class SpinnerView: NSView {
    private static let animationKey = "iTermSpinner"
    private static let lineWidth: CGFloat = 2.25
    // The bar gives an indicator a 16pt square. Stay clear of its edges so the
    // arc is the size of the icons that take its place.
    private static let inset: CGFloat = 1.5

    private let track = CAShapeLayer()
    private let arc = CAShapeLayer()
    private var animating = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for ring in [track, arc] {
            ring.fillColor = nil
            ring.lineWidth = Self.lineWidth
            layer?.addSublayer(ring)
        }
        arc.lineCap = .round
        arc.strokeEnd = 0.3
        layOutRings()
        updateColors()
    }

    required init?(coder: NSCoder) {
        it_fatalError("init(coder:) has not been implemented")
    }

    @objc func startAnimation(_ sender: Any?) {
        animating = true
        updateAnimation()
    }

    @objc func stopAnimation(_ sender: Any?) {
        animating = false
        updateAnimation()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        layOutRings()
    }

    // The bar removes and adds indicators as tabs scroll, which drops a
    // layer’s animations.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateAnimation()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateColors()
    }

    private func updateAnimation() {
        guard animating, window != nil else {
            arc.removeAnimation(forKey: Self.animationKey)
            return
        }
        guard arc.animation(forKey: Self.animationKey) == nil else {
            return
        }
        let turn = CABasicAnimation(keyPath: "transform.rotation.z")
        turn.fromValue = 0
        turn.toValue = -2 * CGFloat.pi
        turn.duration = 0.9
        turn.repeatCount = .infinity
        turn.isRemovedOnCompletion = false
        turn.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
        arc.add(turn, forKey: Self.animationKey)
    }

    private func layOutRings() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let inset = Self.inset + Self.lineWidth / 2
        for ring in [track, arc] {
            ring.frame = bounds
            ring.path = CGPath(ellipseIn: bounds.insetBy(dx: inset, dy: inset), transform: nil)
        }
        CATransaction.commit()
    }

    private func updateColors() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        effectiveAppearance.performAsCurrentDrawingAppearance {
            track.strokeColor = NSColor.systemBlue.withAlphaComponent(0.25).cgColor
            arc.strokeColor = NSColor.systemBlue.cgColor
        }
        CATransaction.commit()
    }
}
