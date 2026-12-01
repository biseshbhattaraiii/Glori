import AppKit
import QuartzCore

@MainActor
final class OverlayWindow: NSPanel {
    private let surfaceView = SurfaceView(frame: .zero)

    init(screen: NSScreen) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]
        contentView = surfaceView
    }

    func update(
        screen: NSScreen,
        surface: VeilSurface,
        strength: DimStrength,
        clearRects: [CGRect],
        gradientPhase: CGFloat,
        wallpaperImage: NSImage?
    ) {
        if frame != screen.frame {
            setFrame(screen.frame, display: true)
        }

        let localRects = clearRects.map {
            $0.offsetBy(dx: -screen.frame.minX, dy: -screen.frame.minY)
        }
        surfaceView.update(
            surface: surface,
            strength: strength,
            clearRects: localRects,
            gradientPhase: gradientPhase,
            wallpaperImage: wallpaperImage
        )
    }
}

@MainActor
private final class SurfaceView: NSView {
    private let blurView = NSVisualEffectView(frame: .zero)
    private let paintedView = PaintedSurfaceView(frame: .zero)
    private let blurMask = CAShapeLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true

        blurView.material = .hudWindow
        blurView.blendingMode = .behindWindow
        blurView.state = .active
        blurView.wantsLayer = true
        blurView.layer?.mask = blurMask

        addSubview(blurView)
        addSubview(paintedView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        blurView.frame = bounds
        paintedView.frame = bounds
        blurMask.frame = bounds
    }

    func update(
        surface: VeilSurface,
        strength: DimStrength,
        clearRects: [CGRect],
        gradientPhase: CGFloat,
        wallpaperImage: NSImage?
    ) {
        let isBlur = surface == .blur
        blurView.isHidden = !isBlur
        paintedView.isHidden = isBlur

        if isBlur {
            updateBlurMask(clearRects: clearRects)
        } else {
            paintedView.surface = surface
            paintedView.strength = strength
            paintedView.clearRects = clearRects
            paintedView.gradientPhase = gradientPhase
            paintedView.wallpaperImage = wallpaperImage
            paintedView.needsDisplay = true
        }
    }

    private func updateBlurMask(clearRects: [CGRect]) {
        let path = CGMutablePath()
        path.addRect(bounds)
        clearRects.forEach { path.addRect($0) }
        blurMask.path = path
        blurMask.fillRule = .evenOdd
        blurMask.fillColor = NSColor.white.cgColor
    }
}

@MainActor
private final class PaintedSurfaceView: NSView {
    var surface: VeilSurface = .dim
    var strength: DimStrength = .balanced
    var clearRects: [CGRect] = []
    var gradientPhase: CGFloat = 0
    var wallpaperImage: NSImage?

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let veilPath = NSBezierPath(rect: bounds)
        clearRects.forEach { veilPath.appendRect($0) }
        veilPath.windingRule = .evenOdd

        NSGraphicsContext.saveGraphicsState()
        veilPath.addClip()

        switch surface {
        case .dim:
            NSColor.black.withAlphaComponent(strength.opacity).setFill()
            bounds.fill()
        case .wallpaper:
            if let wallpaperImage {
                drawWallpaperImage(wallpaperImage)
            } else {
                drawGradientWallpaper()
            }
        case .blur:
            break
        }

        NSGraphicsContext.restoreGraphicsState()
    }

    private func drawGradientWallpaper() {
        let shift = 0.08 * sin(gradientPhase)
        let colors = [
            NSColor(calibratedRed: 0.06 + shift, green: 0.12, blue: 0.31, alpha: 1),
            NSColor(calibratedRed: 0.20, green: 0.12 + shift, blue: 0.48, alpha: 1),
            NSColor(calibratedRed: 0.08, green: 0.35 + shift, blue: 0.46, alpha: 1)
        ]
        NSGradient(colors: colors)?.draw(in: bounds, angle: 22)

        let glowRect = bounds.insetBy(dx: bounds.width * 0.18, dy: bounds.height * 0.18)
        NSColor.white.withAlphaComponent(0.035).setFill()
        NSBezierPath(ovalIn: glowRect).fill()
    }

    private func drawWallpaperImage(_ image: NSImage) {
        let imageSize = image.size
        guard imageSize.width > 0, imageSize.height > 0 else { return }

        let scale = max(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let drawSize = NSSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let drawRect = NSRect(
            x: bounds.midX - drawSize.width / 2,
            y: bounds.midY - drawSize.height / 2,
            width: drawSize.width,
            height: drawSize.height
        )
        image.draw(
            in: drawRect,
            from: .zero,
            operation: .sourceOver,
            fraction: 1,
            respectFlipped: false,
            hints: [.interpolation: NSImageInterpolation.high]
        )
    }
}
