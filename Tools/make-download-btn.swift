#!/usr/bin/env swift
// Generates @3x (1140x228) Liquid Glass download CTA PNGs for zh-Hans / ja / en READMEs,
// automatically reading CFBundleShortVersionString from Info.plist unless overridden on argv[1].
// Pass `--classic` to render the standard Liquid Glass button without 2027 New Year accents.

import AppKit
import CoreGraphics
import Foundation

struct ButtonSpec {
    let filename: String
    let label: String
    let fontSize: CGFloat
}

let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let plistURL = rootURL.appendingPathComponent("Info.plist")

func readInfoPlistVersion() -> String {
    guard let data = try? Data(contentsOf: plistURL),
          let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
          let ver = dict["CFBundleShortVersionString"] as? String,
          !ver.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        fputs("error: failed to read CFBundleShortVersionString from \(plistURL.path)\n", stderr)
        exit(1)
    }
    return ver.trimmingCharacters(in: .whitespacesAndNewlines)
}

let rawArgs = Array(CommandLine.arguments.dropFirst())
let newYearTheme = !rawArgs.contains("--classic")
let positionalArgs = rawArgs.filter { !$0.hasPrefix("--") }
let version = positionalArgs.first ?? readInfoPlistVersion()
let badgeText = "v\(version) · Universal 2"

let specs: [ButtonSpec] = [
    ButtonSpec(filename: "btn-download.png", label: "下载最新版本", fontSize: 19.0),
    ButtonSpec(filename: "btn-download-ja.png", label: "最新版をダウンロード", fontSize: 15.0),
    ButtonSpec(filename: "btn-download-en.png", label: "Download Latest", fontSize: 17.5),
]

// MARK: - 2027 New Year Vector Drawing Helpers (CoreGraphics bottom-left origin)

func drawSparkleStar(in cg: CGContext, center: CGPoint, radius: CGFloat, color: [CGFloat]) {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let inner = radius * 0.24
    let path = CGMutablePath()
    for i in 0..<8 {
        let angle = CGFloat(i) * (.pi / 4.0)
        let r = (i % 2 == 0) ? radius : inner
        let pt = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
        if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
    }
    path.closeSubpath()
    cg.saveGState()
    cg.addPath(path)
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: color)!)
    cg.fillPath()
    cg.restoreGState()
}

func drawGlassFirework(in cg: CGContext, center: CGPoint, radius: CGFloat, alpha: CGFloat) {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    cg.saveGState()
    cg.translateBy(x: center.x, y: center.y)
    cg.setLineCap(.round)
    let rayCount = 8
    for i in 0..<rayCount {
        let angle = CGFloat(i) * (.pi * 2.0 / CGFloat(rayCount)) + .pi / 8.0
        let isPrimary = (i % 2 == 0)
        let r0 = radius * 0.28
        let r1 = radius * (isPrimary ? 1.0 : 0.72)
        let dx = cos(angle)
        let dy = sin(angle)
        let strokeComps: [CGFloat] = isPrimary ? [1.0, 0.96, 0.78, alpha] : [1.0, 1.0, 1.0, alpha * 0.85]
        cg.setStrokeColor(CGColor(colorSpace: colorSpace, components: strokeComps)!)
        cg.setLineWidth(isPrimary ? 0.95 : 0.75)
        cg.move(to: CGPoint(x: dx * r0, y: dy * r0))
        cg.addLine(to: CGPoint(x: dx * r1, y: dy * r1))
        cg.strokePath()

        let dotR: CGFloat = isPrimary ? 1.05 : 0.80
        let tipX = dx * (r1 + dotR + 0.9)
        let tipY = dy * (r1 + dotR + 0.9)
        cg.setFillColor(CGColor(colorSpace: colorSpace, components: [1.0, 0.95, 0.74, min(1.0, alpha * 1.15)])!)
        cg.fillEllipse(in: CGRect(x: tipX - dotR, y: tipY - dotR, width: dotR * 2, height: dotR * 2))
    }
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: [1.0, 0.98, 0.86, min(1.0, alpha * 1.25)])!)
    cg.fillEllipse(in: CGRect(x: -1.1, y: -1.1, width: 2.2, height: 2.2))
    cg.restoreGState()
}

func drawConfettiPetal(in cg: CGContext, center: CGPoint, width: CGFloat, height: CGFloat, angle: CGFloat, color: [CGFloat]) {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    cg.saveGState()
    cg.translateBy(x: center.x, y: center.y)
    cg.rotate(by: angle)
    let rect = CGRect(x: -width / 2.0, y: -height / 2.0, width: width, height: height)
    let path = CGPath(roundedRect: rect, cornerWidth: height / 2.0, cornerHeight: height / 2.0, transform: nil)
    cg.addPath(path)
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: color)!)
    cg.fillPath()
    cg.restoreGState()
}

func drawNewYearBadge2027(in cg: CGContext, center: CGPoint) {
    // Sculptural glossy ruby-crimson & champagne-gold "2027" enamel pin
    // tilted playfully on the top-left corner of the Liquid Glass button.
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let pillW: CGFloat = 43.0
    let pillH: CGFloat = 17.6
    let pillRect = CGRect(x: -pillW / 2.0, y: -pillH / 2.0, width: pillW, height: pillH)
    let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillH / 2.0, cornerHeight: pillH / 2.0, transform: nil)

    cg.saveGState()
    cg.translateBy(x: center.x, y: center.y)
    cg.rotate(by: 0.125) // jaunty +7.2° upward-right tilt on CoreGraphics bottom-left coords (lifts right edge slightly)

    // 1. Soft grounded drop shadow
    cg.saveGState()
    cg.setShadow(
        offset: CGSize(width: 0.4, height: -2.0),
        blur: 3.6,
        color: CGColor(colorSpace: colorSpace, components: [0.16, 0.04, 0.08, 0.36])!
    )
    cg.addPath(pillPath)
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: [0.88, 0.13, 0.23, 1.0])!)
    cg.fillPath()
    cg.restoreGState()

    // 2. Rich Apple-glossy festive crimson gradient fill
    cg.saveGState()
    cg.addPath(pillPath)
    cg.clip()
    let crimsonColors = [
        CGColor(colorSpace: colorSpace, components: [0.99, 0.28, 0.35, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.88, 0.11, 0.22, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.66, 0.05, 0.15, 1.0])!,
    ] as CFArray
    if let grad = CGGradient(colorsSpace: colorSpace, colors: crimsonColors, locations: [0.0, 0.52, 1.0]) {
        cg.drawLinearGradient(
            grad,
            start: CGPoint(x: 0, y: pillRect.maxY),
            end: CGPoint(x: 0, y: pillRect.minY),
            options: []
        )
    }

    // Upper liquid-glass specular gloss arc
    let glossRect = CGRect(x: pillRect.minX + 2.0, y: 0.6, width: pillRect.width - 4.0, height: pillH * 0.46)
    let glossPath = CGPath(roundedRect: glossRect, cornerWidth: glossRect.height / 2.0, cornerHeight: glossRect.height / 2.0, transform: nil)
    cg.addPath(glossPath)
    cg.clip()
    let glossColors = [
        CGColor(colorSpace: colorSpace, components: [1.0, 0.94, 0.88, 0.42])!,
        CGColor(colorSpace: colorSpace, components: [1.0, 0.94, 0.88, 0.0])!,
    ] as CFArray
    if let gGrad = CGGradient(colorsSpace: colorSpace, colors: glossColors, locations: [0.0, 1.0]) {
        cg.drawLinearGradient(
            gGrad,
            start: CGPoint(x: 0, y: glossRect.maxY),
            end: CGPoint(x: 0, y: glossRect.minY),
            options: []
        )
    }
    cg.restoreGState()

    // 3. Champagne-gold metallic outer rim (pops cleanly in both GitHub light & dark modes)
    cg.saveGState()
    cg.addPath(pillPath)
    cg.setLineWidth(1.45)
    cg.replacePathWithStrokedPath()
    cg.clip()
    let goldRimColors = [
        CGColor(colorSpace: colorSpace, components: [1.00, 0.95, 0.72, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.96, 0.76, 0.24, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.82, 0.56, 0.09, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.99, 0.88, 0.50, 1.0])!,
    ] as CFArray
    if let rGrad = CGGradient(colorsSpace: colorSpace, colors: goldRimColors, locations: [0.0, 0.36, 0.74, 1.0]) {
        cg.drawLinearGradient(
            rGrad,
            start: CGPoint(x: pillRect.minX, y: pillRect.maxY),
            end: CGPoint(x: pillRect.maxX, y: pillRect.minY),
            options: []
        )
    }
    cg.restoreGState()

    // 4. Crisp bold "2027" champagne-white lettering
    let numFont = NSFont.monospacedDigitSystemFont(ofSize: 10.6, weight: .heavy)
    let numShadow = NSShadow()
    numShadow.shadowColor = NSColor(calibratedRed: 0.36, green: 0.02, blue: 0.07, alpha: 0.45)
    numShadow.shadowOffset = NSSize(width: 0, height: -0.6)
    numShadow.shadowBlurRadius = 1.0
    let numAttrs: [NSAttributedString.Key: Any] = [
        .font: numFont,
        .foregroundColor: NSColor(calibratedRed: 1.0, green: 0.97, blue: 0.84, alpha: 1.0),
        .shadow: numShadow,
        .kern: CGFloat(0.45),
    ]
    let numStr = NSAttributedString(string: "2027", attributes: numAttrs)
    let numSize = numStr.size()
    numStr.draw(at: NSPoint(x: -numSize.width / 2.0 + 0.15, y: -numSize.height / 2.0 + 0.4))

    cg.restoreGState()
}

func drawFireworkAccent(in cg: CGContext, center: CGPoint) {
    // Festive 3D-shaded champagne-gold & ruby-crimson starburst firework perched on top-right corner.
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    // 1. Radiant starburst rays (alternating burnished gold & glossy crimson)
    cg.saveGState()
    cg.translateBy(x: center.x, y: center.y)
    cg.setShadow(
        offset: CGSize(width: 0, height: -1.2),
        blur: 2.4,
        color: CGColor(colorSpace: colorSpace, components: [0.22, 0.08, 0.02, 0.34])!
    )
    cg.setLineCap(.round)

    let rays: [(CGFloat, CGFloat, CGFloat, Bool)] = [
        // (angleRad, innerR, outerR, isGold)
        (0.20, 2.8, 9.8, true),
        (0.72, 2.6, 7.6, false),
        (1.24, 2.8, 10.0, true),
        (1.76, 2.6, 7.8, false),
        (2.28, 2.8, 10.0, true),
        (2.80, 2.6, 7.6, false),
        (3.32, 2.8, 9.4, true),
        (3.84, 2.6, 7.2, false),
        (4.36, 2.8, 8.8, true),
        (4.88, 2.6, 7.4, false),
        (5.40, 2.8, 9.5, true),
        (5.92, 2.6, 7.6, false),
    ]

    for (angle, r0, r1, isGold) in rays {
        let dx = cos(angle)
        let dy = sin(angle)
        let rayStrokeComps: [CGFloat] = isGold ? [0.95, 0.72, 0.14, 1.0] : [0.91, 0.16, 0.28, 1.0]
        cg.setStrokeColor(CGColor(colorSpace: colorSpace, components: rayStrokeComps)!)
        cg.setLineWidth(isGold ? 1.8 : 1.5)
        cg.move(to: CGPoint(x: dx * r0, y: dy * r0))
        cg.addLine(to: CGPoint(x: dx * r1, y: dy * r1))
        cg.strokePath()

        // Glossy spark bead at ray tip
        let tipDist = r1 + (isGold ? 2.0 : 1.75)
        let dotR: CGFloat = isGold ? 1.4 : 1.2
        let tx = dx * tipDist
        let ty = dy * tipDist
        let tipFillComps: [CGFloat] = isGold ? [0.99, 0.84, 0.26, 1.0] : [0.95, 0.22, 0.34, 1.0]
        cg.setFillColor(CGColor(colorSpace: colorSpace, components: tipFillComps)!)
        cg.fillEllipse(in: CGRect(x: tx - dotR, y: ty - dotR, width: dotR * 2, height: dotR * 2))
    }

    // 2. Sculptural gleaming golden core jewel
    let coreR: CGFloat = 3.5
    let coreRect = CGRect(x: -coreR, y: -coreR, width: coreR * 2, height: coreR * 2)
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: [0.97, 0.76, 0.16, 1.0])!)
    cg.fillEllipse(in: coreRect)
    cg.restoreGState()

    cg.saveGState()
    cg.translateBy(x: center.x, y: center.y)
    cg.addEllipse(in: coreRect)
    cg.clip()
    let coreColors = [
        CGColor(colorSpace: colorSpace, components: [1.00, 0.98, 0.84, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.98, 0.78, 0.18, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.80, 0.50, 0.05, 1.0])!,
    ] as CFArray
    if let g = CGGradient(colorsSpace: colorSpace, colors: coreColors, locations: [0.0, 0.52, 1.0]) {
        cg.drawRadialGradient(
            g,
            startCenter: CGPoint(x: -1.1, y: 1.2),
            startRadius: 0.2,
            endCenter: .zero,
            endRadius: coreR * 1.15,
            options: [.drawsAfterEndLocation]
        )
    }
    cg.restoreGState()

    // Crisp pearl highlight on core
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 0.96, 0.92])!)
    cg.fillEllipse(in: CGRect(x: center.x - 1.7, y: center.y + 0.5, width: 1.9, height: 1.9))
}

// MARK: - Main Button Renderer

func renderButton(spec: ButtonSpec, badgeText: String, outURL: URL) throws {
    let ptW: CGFloat = 380
    let ptH: CGFloat = 76
    let scale: CGFloat = 3
    let pxW = Int(ptW * scale)
    let pxH = Int(ptH * scale)

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pxW,
        pixelsHigh: pxH,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        throw NSError(domain: "MakeDownloadBtn", code: 1)
    }
    rep.size = NSSize(width: ptW, height: ptH)

    NSGraphicsContext.saveGraphicsState()
    guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else {
        throw NSError(domain: "MakeDownloadBtn", code: 2)
    }
    NSGraphicsContext.current = nsCtx
    let cg = nsCtx.cgContext
    cg.setAllowsAntialiasing(true)
    cg.setShouldAntialias(true)
    cg.setShouldSmoothFonts(true)
    cg.interpolationQuality = .high

    // Clear transparent canvas
    cg.clear(CGRect(x: 0, y: 0, width: ptW, height: ptH))

    // Shift button slightly lower by 2pt in holiday mode to give generous 14pt top headroom for the 2027 pin & firework
    let btnRect = CGRect(x: 12, y: newYearTheme ? 10 : 12, width: 356, height: 52)
    let cornerRadius: CGFloat = 17
    let btnPath = CGPath(roundedRect: btnRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    // 1. Soft blue ambient drop shadow
    cg.saveGState()
    cg.setShadow(
        offset: CGSize(width: 0, height: newYearTheme ? -3.8 : -4.5),
        blur: newYearTheme ? 9.0 : 10.5,
        color: CGColor(colorSpace: colorSpace, components: [0.0, 0.46, 1.0, 0.34])!
    )
    cg.addPath(btnPath)
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: [0.07, 0.56, 1.0, 1.0])!)
    cg.fillPath()
    cg.restoreGState()

    // 2. Main glossy Liquid Glass blue vertical gradient
    cg.saveGState()
    cg.addPath(btnPath)
    cg.clip()
    let bgColors = [
        CGColor(colorSpace: colorSpace, components: [0.44, 0.77, 1.00, 1.0])!, // top bright sky
        CGColor(colorSpace: colorSpace, components: [0.16, 0.63, 1.00, 1.0])!, // upper-mid
        CGColor(colorSpace: colorSpace, components: [0.06, 0.55, 1.00, 1.0])!, // center
        CGColor(colorSpace: colorSpace, components: [0.02, 0.48, 0.98, 1.0])!, // bottom rich sapphire
    ] as CFArray
    let bgLocations: [CGFloat] = [0.0, 0.28, 0.62, 1.0]
    if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: bgLocations) {
        cg.drawLinearGradient(
            grad,
            start: CGPoint(x: btnRect.midX, y: btnRect.maxY),
            end: CGPoint(x: btnRect.midX, y: btnRect.minY),
            options: []
        )
    }

    // Subtle upper liquid sheen arc
    cg.saveGState()
    let sheenRect = CGRect(x: btnRect.minX + 6, y: btnRect.midY + 2, width: btnRect.width - 12, height: btnRect.height * 0.52)
    let sheenPath = CGPath(roundedRect: sheenRect, cornerWidth: 14, cornerHeight: 14, transform: nil)
    cg.addPath(sheenPath)
    cg.clip()
    let sheenColors = [
        CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.22])!,
        CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.0])!,
    ] as CFArray
    if let sheenGrad = CGGradient(colorsSpace: colorSpace, colors: sheenColors, locations: [0.0, 1.0]) {
        cg.drawLinearGradient(
            sheenGrad,
            start: CGPoint(x: btnRect.midX, y: btnRect.maxY),
            end: CGPoint(x: btnRect.midX, y: btnRect.midY + 2),
            options: []
        )
    }
    cg.restoreGState()

    // 2027 New Year inside-glass translucent firework blooms & warm champagne micro-sparkles (near edges, clear of text!)
    if newYearTheme {
        drawGlassFirework(in: cg, center: CGPoint(x: btnRect.minX + 13.5, y: btnRect.minY + 11.5), radius: 5.8, alpha: 0.22)
        drawGlassFirework(in: cg, center: CGPoint(x: btnRect.maxX - 13.5, y: btnRect.minY + 11.5), radius: 6.0, alpha: 0.22)
        drawGlassFirework(in: cg, center: CGPoint(x: btnRect.minX + 54, y: btnRect.maxY - 8.5), radius: 4.3, alpha: 0.18)
        drawGlassFirework(in: cg, center: CGPoint(x: btnRect.maxX - 50, y: btnRect.maxY - 9.0), radius: 4.5, alpha: 0.18)

        // Subtle warm-gold & champagne 4-point New Year glints
        drawSparkleStar(in: cg, center: CGPoint(x: btnRect.minX + 35, y: btnRect.minY + 10.5), radius: 3.3, color: [1.0, 0.94, 0.66, 0.66])
        drawSparkleStar(in: cg, center: CGPoint(x: btnRect.maxX - 36, y: btnRect.minY + 11.0), radius: 3.1, color: [1.0, 0.94, 0.66, 0.62])
        drawSparkleStar(in: cg, center: CGPoint(x: btnRect.midX + 6, y: btnRect.maxY - 7.5), radius: 2.8, color: [1.0, 0.97, 0.80, 0.58])

        // Gentle champagne & warm-gold bokeh sparks
        let sparkDots: [(CGFloat, CGFloat, CGFloat, [CGFloat])] = [
            (btnRect.minX + 24, btnRect.maxY - 17, 1.4, [1.0, 0.95, 0.72, 0.40]),
            (btnRect.minX + 86, btnRect.minY + 7.5, 1.25, [1.0, 0.96, 0.78, 0.30]),
            (btnRect.midX - 14, btnRect.minY + 7.0, 1.3, [1.0, 0.92, 0.70, 0.28]),
            (btnRect.maxX - 66, btnRect.minY + 8.0, 1.25, [1.0, 0.96, 0.78, 0.32]),
            (btnRect.maxX - 12, btnRect.midY + 6.0, 1.5, [1.0, 0.95, 0.72, 0.38]),
        ]
        for (dx, dy, dr, col) in sparkDots {
            cg.setFillColor(CGColor(colorSpace: colorSpace, components: col)!)
            cg.fillEllipse(in: CGRect(x: dx - dr, y: dy - dr, width: dr * 2, height: dr * 2))
        }
    }
    cg.restoreGState()

    // 3. Outer crisp blue border + inner Liquid Glass specular rim
    cg.saveGState()
    cg.addPath(btnPath)
    cg.setStrokeColor(CGColor(colorSpace: colorSpace, components: [0.02, 0.43, 0.92, 1.0])!)
    cg.setLineWidth(1.2)
    cg.strokePath()

    let innerRect = btnRect.insetBy(dx: 1.5, dy: 1.5)
    let innerPath = CGPath(roundedRect: innerRect, cornerWidth: cornerRadius - 1.5, cornerHeight: cornerRadius - 1.5, transform: nil)
    cg.addPath(innerPath)
    cg.setLineWidth(1.1)
    cg.replacePathWithStrokedPath()
    cg.clip()
    let rimColors = [
        CGColor(colorSpace: colorSpace, components: [0.88, 0.96, 1.0, 0.85])!,
        CGColor(colorSpace: colorSpace, components: [0.70, 0.88, 1.0, 0.45])!,
        CGColor(colorSpace: colorSpace, components: [0.82, 0.93, 1.0, 0.72])!,
    ] as CFArray
    if let rimGrad = CGGradient(colorsSpace: colorSpace, colors: rimColors, locations: [0.0, 0.5, 1.0]) {
        cg.drawLinearGradient(
            rimGrad,
            start: CGPoint(x: innerRect.midX, y: innerRect.maxY),
            end: CGPoint(x: innerRect.midX, y: innerRect.minY),
            options: []
        )
    }
    cg.restoreGState()

    // 4. Measure icon + main label + version pill badge for perfect horizontal & vertical centering
    let labelFont = NSFont.systemFont(ofSize: spec.fontSize, weight: .semibold)
    let labelShadow = NSShadow()
    labelShadow.shadowColor = NSColor(calibratedWhite: 0, alpha: 0.14)
    labelShadow.shadowOffset = NSSize(width: 0, height: -0.7)
    labelShadow.shadowBlurRadius = 1.5
    let labelAttrs: [NSAttributedString.Key: Any] = [
        .font: labelFont,
        .foregroundColor: NSColor.white,
        .shadow: labelShadow,
    ]
    let labelStr = NSAttributedString(string: spec.label, attributes: labelAttrs)
    let labelSize = labelStr.size()

    let badgeFont = NSFont.monospacedDigitSystemFont(ofSize: 12.0, weight: .semibold)
    let badgeAttrs: [NSAttributedString.Key: Any] = [
        .font: badgeFont,
        .foregroundColor: NSColor.white,
    ]
    let badgeStr = NSAttributedString(string: badgeText, attributes: badgeAttrs)
    let badgeTextSize = badgeStr.size()
    let badgePadX: CGFloat = 11.5
    let badgeW = ceil(badgeTextSize.width) + badgePadX * 2
    let badgeH: CGFloat = 25.0

    let iconSize: CGFloat = 17.5
    let gapIconLabel: CGFloat = 9.0
    let gapLabelBadge: CGFloat = 11.5
    let totalW = iconSize + gapIconLabel + ceil(labelSize.width) + gapLabelBadge + badgeW
    let startX = round(btnRect.midX - totalW / 2.0)

    // 5. Crisp vector download icon (arrow + tray bar)
    let iconCenterX = startX + iconSize / 2.0
    let iconCenterY = btnRect.midY
    cg.saveGState()
    cg.setStrokeColor(NSColor.white.cgColor)
    cg.setLineWidth(2.05)
    cg.setLineCap(.round)
    cg.setLineJoin(.round)
    cg.move(to: CGPoint(x: iconCenterX, y: iconCenterY + 8.0))
    cg.addLine(to: CGPoint(x: iconCenterX, y: iconCenterY - 3.5))
    cg.move(to: CGPoint(x: iconCenterX - 5.2, y: iconCenterY + 1.2))
    cg.addLine(to: CGPoint(x: iconCenterX, y: iconCenterY - 4.0))
    cg.addLine(to: CGPoint(x: iconCenterX + 5.2, y: iconCenterY + 1.2))
    cg.move(to: CGPoint(x: iconCenterX - 6.2, y: iconCenterY - 8.2))
    cg.addLine(to: CGPoint(x: iconCenterX + 6.2, y: iconCenterY - 8.2))
    cg.strokePath()
    cg.restoreGState()

    // 6. Main label
    let labelX = startX + iconSize + gapIconLabel
    let labelY = btnRect.midY - labelSize.height / 2.0 + 0.5
    labelStr.draw(at: NSPoint(x: labelX, y: labelY))

    // 7. Translucent glass version pill badge
    let badgeX = labelX + ceil(labelSize.width) + gapLabelBadge
    let badgeY = btnRect.midY - badgeH / 2.0
    let badgeRect = CGRect(x: badgeX, y: badgeY, width: badgeW, height: badgeH)
    let badgePath = CGPath(roundedRect: badgeRect, cornerWidth: badgeH / 2.0, cornerHeight: badgeH / 2.0, transform: nil)
    cg.saveGState()
    cg.addPath(badgePath)
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.15])!)
    cg.fillPath()
    cg.addPath(badgePath)
    cg.setStrokeColor(CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.56])!)
    cg.setLineWidth(1.0)
    cg.strokePath()
    cg.restoreGState()

    let badgeTextX = badgeRect.midX - badgeTextSize.width / 2.0
    let badgeTextY = badgeRect.midY - badgeTextSize.height / 2.0 + 0.5
    badgeStr.draw(at: NSPoint(x: badgeTextX, y: badgeTextY))

    // 8. 2027 New Year exterior ornaments resting cleanly on corners & top rim (zero overlap with text/badge!)
    if newYearTheme {
        // Glossy ruby-crimson & champagne-gold "2027" enamel badge perched on top-left corner
        drawNewYearBadge2027(in: cg, center: CGPoint(x: btnRect.minX + 18.0, y: btnRect.maxY + 0.0))

        // Radiant golden-crimson firework burst on top-right corner
        drawFireworkAccent(in: cg, center: CGPoint(x: btnRect.maxX - 7.5, y: btnRect.maxY - 1.4))

        // Delicate celebratory golden sparkles & tiny confetti petals along top rim
        drawSparkleStar(in: cg, center: CGPoint(x: btnRect.minX + 51.0, y: btnRect.maxY + 7.2), radius: 3.7, color: [0.96, 0.74, 0.16, 0.94])
        drawSparkleStar(in: cg, center: CGPoint(x: btnRect.minX + 148.0, y: btnRect.maxY + 6.4), radius: 2.7, color: [0.96, 0.74, 0.16, 0.80])
        drawSparkleStar(in: cg, center: CGPoint(x: btnRect.maxX - 38.0, y: btnRect.maxY + 7.6), radius: 3.4, color: [0.96, 0.74, 0.16, 0.92])

        drawConfettiPetal(in: cg, center: CGPoint(x: btnRect.minX + 66.0, y: btnRect.maxY + 5.0), width: 4.8, height: 2.0, angle: -0.48, color: [0.92, 0.18, 0.30, 0.86])
        drawConfettiPetal(in: cg, center: CGPoint(x: btnRect.midX - 18.0, y: btnRect.maxY + 5.8), width: 4.2, height: 1.9, angle: 0.42, color: [0.96, 0.74, 0.16, 0.82])
        drawConfettiPetal(in: cg, center: CGPoint(x: btnRect.midX + 46.0, y: btnRect.maxY + 5.4), width: 4.4, height: 1.9, angle: -0.35, color: [0.92, 0.18, 0.30, 0.80])
        drawConfettiPetal(in: cg, center: CGPoint(x: btnRect.maxX - 54.0, y: btnRect.maxY + 4.8), width: 4.8, height: 2.0, angle: 0.52, color: [0.96, 0.74, 0.16, 0.88])
    }

    NSGraphicsContext.restoreGraphicsState()

    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "MakeDownloadBtn", code: 3)
    }
    try pngData.write(to: outURL)
}

let assetsDir = rootURL.appendingPathComponent("assets")
for spec in specs {
    let outURL = assetsDir.appendingPathComponent(spec.filename)
    try renderButton(spec: spec, badgeText: badgeText, outURL: outURL)
    print("Generated: \(outURL.path) (\(badgeText)\(newYearTheme ? " · New Year 2027" : ""))")
}
