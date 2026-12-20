import UIKit

enum Mood { case idle, listening, thinking, speaking }

final class AvatarView: UIView {
    private let face = CALayer()
    private let body = CAShapeLayer()
    private let eyes = CALayer()
    private let eyeL = CAShapeLayer()
    private let eyeR = CAShapeLayer()
    private let mouth = CAShapeLayer()
    private let ring = CAShapeLayer()
    private var blinkTimer: Timer?
    private var mood: Mood = .idle
    private var size: CGFloat = 0

    private let dark = UIColor(red: 0.07, green: 0.09, blue: 0.16, alpha: 1).cgColor

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    deinit { blinkTimer?.invalidate() }

    private func setup() {
        backgroundColor = .clear
        layer.addSublayer(ring)
        layer.addSublayer(face)
        face.addSublayer(body)
        face.addSublayer(eyes)
        eyes.addSublayer(eyeL)
        eyes.addSublayer(eyeR)
        face.addSublayer(mouth)

        ring.fillColor = nil
        ring.strokeColor = UIColor.white.cgColor
        ring.lineWidth = 4
        ring.opacity = 0

        body.fillColor = color(for: .idle)
        eyeL.fillColor = dark
        eyeR.fillColor = dark
        mouth.strokeColor = dark
        mouth.fillColor = nil
        mouth.lineWidth = 5
        mouth.lineCap = .round

        startBreathing()
        scheduleBlink()
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    @objc private func refresh() {
        startBreathing()
        setMood(mood)
    }

    private func color(for m: Mood) -> CGColor {
        switch m {
        case .idle: return UIColor(red: 0.35, green: 0.62, blue: 1.0, alpha: 1).cgColor
        case .listening: return UIColor(red: 0.30, green: 0.80, blue: 0.55, alpha: 1).cgColor
        case .thinking: return UIColor(red: 0.62, green: 0.50, blue: 0.95, alpha: 1).cgColor
        case .speaking: return UIColor(red: 1.0, green: 0.65, blue: 0.30, alpha: 1).cgColor
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let s = min(bounds.width, bounds.height) * 0.78
        size = s
        let c = CGPoint(x: bounds.midX, y: bounds.midY)

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        face.bounds = CGRect(x: 0, y: 0, width: s, height: s)
        face.position = c
        body.frame = face.bounds
        body.path = UIBezierPath(ovalIn: face.bounds).cgPath

        eyes.bounds = face.bounds
        eyes.position = CGPoint(x: s / 2, y: s / 2)
        let ew = s * 0.13
        let eh = s * 0.20
        for (e, x) in [(eyeL, s * 0.34), (eyeR, s * 0.66)] {
            e.bounds = CGRect(x: 0, y: 0, width: ew, height: eh)
            e.position = CGPoint(x: x, y: s * 0.42)
            e.path = UIBezierPath(ovalIn: e.bounds).cgPath
        }

        mouth.bounds = CGRect(x: 0, y: 0, width: s * 0.30, height: s * 0.14)
        mouth.position = CGPoint(x: s / 2, y: s * 0.66)
        applyMouth()

        ring.bounds = CGRect(x: 0, y: 0, width: s, height: s)
        ring.position = c
        ring.path = UIBezierPath(ovalIn: ring.bounds).cgPath

        CATransaction.commit()
    }

    private func mouthPath(closed: Bool) -> CGPath {
        let w = mouth.bounds.width
        let h = mouth.bounds.height
        let p = UIBezierPath()
        p.move(to: CGPoint(x: 0, y: h * 0.2))
        p.addQuadCurve(to: CGPoint(x: w, y: h * 0.2), controlPoint: CGPoint(x: w / 2, y: h * 1.6))
        if closed { p.close() }
        return p.cgPath
    }

    private func applyMouth() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if mood == .speaking {
            mouth.path = mouthPath(closed: true)
            mouth.fillColor = dark
        } else {
            mouth.path = mouthPath(closed: false)
            mouth.fillColor = nil
        }
        CATransaction.commit()
    }

    private func startBreathing() {
        let a = CABasicAnimation(keyPath: "transform.scale")
        a.fromValue = 1.0
        a.toValue = 1.03
        a.duration = 1.8
        a.autoreverses = true
        a.repeatCount = .infinity
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        face.add(a, forKey: "breath")
    }

    func setMood(_ m: Mood) {
        mood = m
        ring.removeAnimation(forKey: "pulseScale")
        ring.removeAnimation(forKey: "pulseFade")
        eyes.removeAnimation(forKey: "look")
        mouth.removeAnimation(forKey: "talk")

        CATransaction.begin()
        CATransaction.setAnimationDuration(0.25)
        body.fillColor = color(for: m)
        CATransaction.commit()
        applyMouth()

        switch m {
        case .idle:
            break
        case .listening:
            let sc = CABasicAnimation(keyPath: "transform.scale")
            sc.fromValue = 1.0
            sc.toValue = 1.2
            sc.duration = 1.0
            sc.repeatCount = .infinity
            ring.add(sc, forKey: "pulseScale")
            let fd = CABasicAnimation(keyPath: "opacity")
            fd.fromValue = 0.8
            fd.toValue = 0.0
            fd.duration = 1.0
            fd.repeatCount = .infinity
            ring.add(fd, forKey: "pulseFade")
        case .thinking:
            let look = CABasicAnimation(keyPath: "transform.translation.x")
            look.fromValue = -size * 0.04
            look.toValue = size * 0.04
            look.duration = 0.6
            look.autoreverses = true
            look.repeatCount = .infinity
            look.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            eyes.add(look, forKey: "look")
        case .speaking:
            let talk = CABasicAnimation(keyPath: "transform.scale.y")
            talk.fromValue = 0.35
            talk.toValue = 1.0
            talk.duration = 0.18
            talk.autoreverses = true
            talk.repeatCount = .infinity
            mouth.add(talk, forKey: "talk")
        }
    }

    func bounce() {
        let sp = CASpringAnimation(keyPath: "transform.scale")
        sp.fromValue = 0.88
        sp.toValue = 1.0
        sp.mass = 1
        sp.stiffness = 200
        sp.damping = 8
        sp.duration = sp.settlingDuration
        face.add(sp, forKey: "bounce")
    }

    private func scheduleBlink() {
        blinkTimer?.invalidate()
        let delay = 2.0 + Double(arc4random_uniform(3000)) / 1000.0
        blinkTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            self?.blink()
            self?.scheduleBlink()
        }
    }

    private func blink() {
        for e in [eyeL, eyeR] {
            let a = CABasicAnimation(keyPath: "transform.scale.y")
            a.fromValue = 1.0
            a.toValue = 0.1
            a.duration = 0.09
            a.autoreverses = true
            e.add(a, forKey: "blink")
        }
    }
}
