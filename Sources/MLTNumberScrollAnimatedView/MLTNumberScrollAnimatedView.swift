import UIKit
import QuartzCore

/// Displays text in input order and rolls each changing decimal digit independently.
public class MLTNumberScrollAnimatedView: UIView {
    private let font: UIFont
    private let textColor: UIColor
    private let contentLayer = CALayer()
    private var slots: [Slot] = []
    private var retiring: [Slot] = []
    private var currentValue: String?
    private var generation = 0
    private var totalWidth: CGFloat = 0
    private var renderScale: CGFloat = 0
    private var renderColor: UIColor?
    private var glyphs: [Character: Artwork] = [:]
    private var strips: [UInt32: Artwork] = [:]

    private struct Artwork {
        let width: CGFloat
        let image: CGImage?
    }

    private final class Slot {
        var character: Character
        let viewport = CALayer()
        let strip = CALayer()

        init(_ character: Character) {
            self.character = character
            viewport.anchorPoint = .zero
            viewport.masksToBounds = true
            strip.anchorPoint = .zero
            viewport.addSublayer(strip)
        }
    }

    public init(font: UIFont, textColor: UIColor) {
        self.font = font
        self.textColor = textColor
        super.init(frame: .zero)
        layer.addSublayer(contentLayer)
        isAccessibilityElement = false
        accessibilityTraits = .staticText
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override var intrinsicContentSize: CGSize {
        CGSize(width: totalWidth, height: slots.isEmpty ? 0 : rowHeight)
    }

    private var rowHeight: CGFloat { max(1, ceil(font.lineHeight)) }

    public override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        contentLayer.position = CGPoint(x: bounds.minX, y: bounds.midY - rowHeight / 2)
        CATransaction.commit()
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        refreshArtwork()
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        refreshArtwork()
    }

    /// First values, clears, and off-window updates are applied immediately.
    /// An unchanged value is a no-op. A newer update cancels an in-flight completion.
    public func setValue(_ newValue: String?, animated: Bool = true, completion: (() -> Void)? = nil) {
        let value = newValue.flatMap { $0.isEmpty ? nil : $0 }
        guard currentValue != value else { return }
        let characters = Array(value ?? "")
        let shouldAnimate = animated && !slots.isEmpty && !characters.isEmpty &&
            window != nil && !UIAccessibility.isReduceMotionEnabled
        currentValue = value
        accessibilityLabel = value
        isAccessibilityElement = value != nil
        generation += 1
        let update = generation
        refreshArtwork()

        let oldSlots = slots
        let matches = matchingSlots(from: oldSlots.map(\.character), to: characters)
        var reused = Set<Int>()
        var x: CGFloat = 0

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if shouldAnimate {
            CATransaction.setCompletionBlock { [weak self] in
                DispatchQueue.main.async {
                    guard let self = self, self.generation == update else { return }
                    self.retiring.forEach { $0.viewport.removeFromSuperlayer() }
                    self.retiring.removeAll(keepingCapacity: true)
                    completion?()
                }
            }
        }
        retiring.forEach { $0.viewport.removeFromSuperlayer() }
        retiring.removeAll(keepingCapacity: true)

        slots = zip(characters, matches).map { character, match in
            let slot: Slot
            if let match = match {
                reused.insert(match)
                slot = oldSlots[match]
            } else {
                slot = Slot(character)
                contentLayer.addSublayer(slot.viewport)
            }

            let isNew = match == nil
            let visibleViewport = slot.viewport.presentation()
            let visibleStrip = slot.strip.presentation()
            let previousX = visibleViewport?.position.x ?? slot.viewport.position.x
            let previousOpacity = visibleViewport?.opacity ?? slot.viewport.opacity
            let previousY = visibleStrip?.position.y ?? slot.strip.position.y
            let changed = slot.character != character
            slot.character = character
            if isNew || changed {
                configure(slot, replaceContents: isNew)
            }

            let nextPosition = CGPoint(x: x, y: 0)
            x += slot.viewport.bounds.width
            slot.viewport.position = nextPosition
            slot.viewport.opacity = 1

            if shouldAnimate {
                if !isNew, previousX != nextPosition.x {
                    animate(slot.viewport, "position.x", from: previousX, to: nextPosition.x)
                } else {
                    slot.viewport.removeAnimation(forKey: "position.x")
                }
                let targetY = slot.strip.position.y
                if !isNew, previousY != targetY {
                    animate(slot.strip, "position.y", from: previousY, to: targetY)
                } else {
                    slot.strip.removeAnimation(forKey: "position.y")
                }
                if isNew || previousOpacity < 1 {
                    animate(slot.viewport, "opacity", from: isNew ? 0 : CGFloat(previousOpacity), to: 1)
                }
            } else {
                slot.viewport.removeAllAnimations()
                slot.strip.removeAllAnimations()
            }
            return slot
        }

        for (index, slot) in oldSlots.enumerated() where !reused.contains(index) {
            if shouldAnimate {
                let visible = slot.viewport.presentation()
                let opacity = visible?.opacity ?? slot.viewport.opacity
                slot.viewport.position = visible?.position ?? slot.viewport.position
                slot.viewport.removeAnimation(forKey: "position.x")
                slot.viewport.opacity = 0
                animate(slot.viewport, "opacity", from: CGFloat(opacity), to: 0)
                retiring.append(slot)
            } else {
                slot.viewport.removeFromSuperlayer()
            }
        }

        CATransaction.commit()

        if x != totalWidth || oldSlots.isEmpty != slots.isEmpty {
            totalWidth = x
            invalidateIntrinsicContentSize()
            setNeedsLayout()
        }
        if !shouldAnimate { completion?() }
    }

    private func animate(_ layer: CALayer, _ keyPath: String, from: CGFloat, to: CGFloat) {
        let animation = CABasicAnimation(keyPath: keyPath)
        animation.fromValue = from
        animation.toValue = to
        animation.duration = 0.65
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(animation, forKey: keyPath)
    }

    private func configure(_ slot: Slot, replaceContents: Bool = true) {
        if let digit = DecimalGlyph(slot.character) {
            if replaceContents {
                let artwork = digitStrip(zero: digit.zero)
                apply(artwork, rows: 10, to: slot)
            }
            slot.strip.position = CGPoint(x: 0, y: -CGFloat(digit.value) * rowHeight)
        } else if replaceContents {
            apply(singleGlyph(slot.character), rows: 1, to: slot)
            slot.strip.position = .zero
        }
    }

    private func apply(_ artwork: Artwork, rows: Int, to slot: Slot) {
        slot.viewport.bounds = CGRect(x: 0, y: 0, width: artwork.width, height: rowHeight)
        slot.strip.bounds = CGRect(x: 0, y: 0, width: artwork.width, height: rowHeight * CGFloat(rows))
        slot.strip.contentsScale = renderScale
        slot.strip.contents = artwork.image
    }

    private func refreshArtwork() {
        let scale = window?.screen.scale ?? max(1, traitCollection.displayScale)
        let color: UIColor
        if #available(iOS 13.0, *) {
            color = textColor.resolvedColor(with: traitCollection)
        } else {
            color = textColor
        }
        guard scale != renderScale || color != renderColor else { return }
        renderScale = scale
        renderColor = color
        glyphs.removeAll(keepingCapacity: true)
        strips.removeAll(keepingCapacity: true)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        var x: CGFloat = 0
        for slot in slots {
            configure(slot)
            slot.viewport.position = CGPoint(x: x, y: 0)
            x += slot.viewport.bounds.width
        }
        CATransaction.commit()
        if x != totalWidth {
            totalWidth = x
            invalidateIntrinsicContentSize()
        }
    }

    private func singleGlyph(_ character: Character) -> Artwork {
        if let cached = glyphs[character] { return cached }
        let artwork = rasterize([String(character)])
        if glyphs.count >= 128 { glyphs.removeAll(keepingCapacity: true) }
        glyphs[character] = artwork
        return artwork
    }

    private func digitStrip(zero: UInt32) -> Artwork {
        if let cached = strips[zero] { return cached }
        let artwork = rasterize((0..<10).map { offset in
            Unicode.Scalar(zero + UInt32(offset)).map { String($0) } ?? String(offset)
        })
        if strips.count >= 8 { strips.removeAll(keepingCapacity: true) }
        strips[zero] = artwork
        return artwork
    }

    // One pre-rendered texture per digit set, shared by every wheel. Nothing
    // redraws during a roll; Core Animation moves the strip inside its clip.
    private func rasterize(_ rows: [String]) -> Artwork {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: renderColor ?? textColor
        ]
        let strings = rows.map { $0 as NSString }
        let widths = strings.map { $0.size(withAttributes: attributes).width }
        let width = max(1, ceil((widths.max() ?? 0) * renderScale) / renderScale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = renderScale
        let size = CGSize(width: width, height: rowHeight * CGFloat(rows.count))
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            for (index, text) in strings.enumerated() {
                text.draw(at: CGPoint(x: (width - widths[index]) / 2, y: CGFloat(index) * rowHeight),
                          withAttributes: attributes)
            }
        }.cgImage
        return Artwork(width: width, image: image)
    }
}
