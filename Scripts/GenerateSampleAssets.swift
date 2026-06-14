import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct DemoScreen {
    let name: String
    let title: String
    let subtitle: String
    let accent: NSColor
    let background: NSColor
    let card: NSColor
    let button: NSColor
    let topOffset: CGFloat
    let horizontalInset: CGFloat
    let buttonOffset: CGFloat
}

struct SamplePair {
    let slug: String
    let displayName: String
    let intent: String
    let figma: DemoScreen
    let app: DemoScreen
}

let canvasSize = CGSize(width: 390, height: 844)
let samplesRoot = URL(fileURLWithPath: "Samples", isDirectory: true)
let docsRoot = URL(fileURLWithPath: "Docs", isDirectory: true)

let samplePairs: [SamplePair] = [
    SamplePair(
        slug: "01-onboarding-spacing-and-button",
        displayName: "Onboarding spacing and CTA color",
        intent: "The app shifts the hero card lower, narrows the horizontal padding, and uses the wrong CTA color.",
        figma: DemoScreen(
            name: "Figma",
            title: "Launch faster",
            subtitle: "Ship polished mobile screens with fewer review loops.",
            accent: color(41, 91, 255),
            background: color(246, 248, 251),
            card: .white,
            button: color(41, 91, 255),
            topOffset: 92,
            horizontalInset: 28,
            buttonOffset: 0
        ),
        app: DemoScreen(
            name: "App",
            title: "Launch faster",
            subtitle: "Ship polished mobile screens with fewer review loops.",
            accent: color(41, 91, 255),
            background: color(248, 249, 252),
            card: .white,
            button: color(20, 151, 117),
            topOffset: 126,
            horizontalInset: 18,
            buttonOffset: 18
        )
    ),
    SamplePair(
        slug: "02-checkout-surface-and-padding",
        displayName: "Checkout surface and padding drift",
        intent: "The app card surface is warmer than the reference, left/right padding changed, and the pay button is vertically displaced.",
        figma: DemoScreen(
            name: "Figma",
            title: "Confirm order",
            subtitle: "Delivery today between 4:00 PM and 6:00 PM.",
            accent: color(229, 79, 54),
            background: color(242, 245, 240),
            card: color(255, 255, 255),
            button: color(229, 79, 54),
            topOffset: 74,
            horizontalInset: 24,
            buttonOffset: 0
        ),
        app: DemoScreen(
            name: "App",
            title: "Confirm order",
            subtitle: "Delivery today between 4:00 PM and 6:00 PM.",
            accent: color(229, 79, 54),
            background: color(242, 245, 240),
            card: color(255, 248, 238),
            button: color(202, 58, 47),
            topOffset: 72,
            horizontalInset: 38,
            buttonOffset: 24
        )
    ),
    SamplePair(
        slug: "03-profile-header-alignment",
        displayName: "Profile header alignment and tint",
        intent: "The app header content is left-shifted, the avatar tint differs, and the lower action area has extra vertical space.",
        figma: DemoScreen(
            name: "Figma",
            title: "Mina Park",
            subtitle: "Senior iOS Engineer",
            accent: color(111, 73, 214),
            background: color(247, 246, 252),
            card: .white,
            button: color(111, 73, 214),
            topOffset: 102,
            horizontalInset: 30,
            buttonOffset: 0
        ),
        app: DemoScreen(
            name: "App",
            title: "Mina Park",
            subtitle: "Senior iOS Engineer",
            accent: color(71, 122, 205),
            background: color(247, 246, 252),
            card: .white,
            button: color(111, 73, 214),
            topOffset: 100,
            horizontalInset: 16,
            buttonOffset: 34
        )
    )
]

try FileManager.default.createDirectory(at: samplesRoot, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: docsRoot, withIntermediateDirectories: true)

for pair in samplePairs {
    let sampleDirectory = samplesRoot.appendingPathComponent(pair.slug, isDirectory: true)
    try FileManager.default.createDirectory(at: sampleDirectory, withIntermediateDirectories: true)

    let figmaURL = sampleDirectory.appendingPathComponent("figma-reference.png")
    let appURL = sampleDirectory.appendingPathComponent("app-screenshot.png")
    try writePNG(renderScreen(pair.figma), to: figmaURL)
    try writePNG(renderScreen(pair.app), to: appURL)

    let notes = """
    # \(pair.displayName)

    \(pair.intent)

    ## Files

    - `figma-reference.png`: design reference.
    - `app-screenshot.png`: implemented app screenshot with intentional visual drift.

    ## Expected Findings

    - At least one spacing finding around top margin, horizontal padding, or vertical alignment.
    - At least one color finding with sampled hex values.
    - Confidence should remain framed as approximate because the MVP samples major regions rather than component semantics.
    """

    try notes.write(to: sampleDirectory.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)
}

try writeDemoGIF(to: docsRoot.appendingPathComponent("walkthrough.gif"))

func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> NSColor {
    NSColor(calibratedRed: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
}

func renderScreen(_ screen: DemoScreen) -> NSImage {
    let image = NSImage(size: canvasSize)
    image.lockFocus()

    screen.background.setFill()
    NSRect(origin: .zero, size: canvasSize).fill()

    drawStatusBar()
    drawHeader(screen)
    drawContentCard(screen)
    drawBottomAction(screen)

    image.unlockFocus()
    return image
}

func drawStatusBar() {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 14, weight: .semibold),
        .foregroundColor: color(37, 43, 53),
        .paragraphStyle: paragraph
    ]
    "9:41".draw(in: NSRect(x: 18, y: 18, width: 54, height: 18), withAttributes: attributes)
}

func drawHeader(_ screen: DemoScreen) {
    screen.accent.setFill()
    NSBezierPath(roundedRect: NSRect(x: screen.horizontalInset, y: screen.topOffset, width: 72, height: 72), xRadius: 22, yRadius: 22).fill()

    drawText(screen.title, x: screen.horizontalInset, y: screen.topOffset + 96, width: 300, fontSize: 32, weight: .bold, color: color(23, 31, 43))
    drawText(screen.subtitle, x: screen.horizontalInset, y: screen.topOffset + 142, width: 300, fontSize: 16, weight: .regular, color: color(92, 101, 116))
}

func drawContentCard(_ screen: DemoScreen) {
    let cardY = screen.topOffset + 208
    let cardWidth = canvasSize.width - (screen.horizontalInset * 2)
    screen.card.setFill()
    NSBezierPath(roundedRect: NSRect(x: screen.horizontalInset, y: cardY, width: cardWidth, height: 204), xRadius: 18, yRadius: 18).fill()

    color(224, 229, 238).setStroke()
    let border = NSBezierPath(roundedRect: NSRect(x: screen.horizontalInset, y: cardY, width: cardWidth, height: 204), xRadius: 18, yRadius: 18)
    border.lineWidth = 1
    border.stroke()

    for index in 0..<3 {
        let y = cardY + 28 + CGFloat(index * 54)
        color(226, 232, 240).setFill()
        NSBezierPath(roundedRect: NSRect(x: screen.horizontalInset + 24, y: y, width: cardWidth - 48, height: 14), xRadius: 7, yRadius: 7).fill()
        color(203, 213, 225).setFill()
        NSBezierPath(roundedRect: NSRect(x: screen.horizontalInset + 24, y: y + 24, width: cardWidth * 0.54, height: 10), xRadius: 5, yRadius: 5).fill()
    }
}

func drawBottomAction(_ screen: DemoScreen) {
    let buttonY = screen.topOffset + 462 + screen.buttonOffset
    screen.button.setFill()
    NSBezierPath(roundedRect: NSRect(x: screen.horizontalInset, y: buttonY, width: canvasSize.width - (screen.horizontalInset * 2), height: 56), xRadius: 16, yRadius: 16).fill()

    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 17, weight: .semibold),
        .foregroundColor: NSColor.white,
        .paragraphStyle: paragraph
    ]
    "Continue".draw(in: NSRect(x: screen.horizontalInset, y: buttonY + 17, width: canvasSize.width - (screen.horizontalInset * 2), height: 24), withAttributes: attributes)
}

func drawText(_ text: String, x: CGFloat, y: CGFloat, width: CGFloat, fontSize: CGFloat, weight: NSFont.Weight, color: NSColor) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.lineBreakMode = .byWordWrapping
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: fontSize, weight: weight),
        .foregroundColor: color,
        .paragraphStyle: paragraph
    ]
    text.draw(in: NSRect(x: x, y: y, width: width, height: fontSize * 2.4), withAttributes: attributes)
}

func writePNG(_ image: NSImage, to url: URL) throws {
    guard let data = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: data),
          let png = bitmap.representation(using: .png, properties: [:])
    else {
        throw CocoaError(.fileWriteUnknown)
    }

    try png.write(to: url)
}

func writeDemoGIF(to url: URL) throws {
    let frames = [
        demoFrame(title: "Drop app screenshot", subtitle: "app-screenshot.png", highlightLeft: true, highlightRight: false, showReport: false),
        demoFrame(title: "Drop Figma reference", subtitle: "figma-reference.png", highlightLeft: false, highlightRight: true, showReport: false),
        demoFrame(title: "Run comparison", subtitle: "Mock provider keeps the workflow offline", highlightLeft: true, highlightRight: true, showReport: false),
        demoFrame(title: "Copy Markdown report", subtitle: "Spacing and color findings are grouped for a PR", highlightLeft: true, highlightRight: true, showReport: true)
    ]

    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames.count, nil) else {
        throw CocoaError(.fileWriteUnknown)
    }

    let gifProperties: [CFString: Any] = [
        kCGImagePropertyGIFDictionary: [
            kCGImagePropertyGIFLoopCount: 0
        ]
    ]
    CGImageDestinationSetProperties(destination, gifProperties as CFDictionary)

    let frameProperties: [CFString: Any] = [
        kCGImagePropertyGIFDictionary: [
            kCGImagePropertyGIFDelayTime: 1.1
        ]
    ]

    for frame in frames {
        guard let cgImage = frame.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, cgImage, frameProperties as CFDictionary)
    }

    guard CGImageDestinationFinalize(destination) else {
        throw CocoaError(.fileWriteUnknown)
    }
}

func demoFrame(title: String, subtitle: String, highlightLeft: Bool, highlightRight: Bool, showReport: Bool) -> NSImage {
    let size = CGSize(width: 960, height: 620)
    let image = NSImage(size: size)
    image.lockFocus()

    color(245, 247, 250).setFill()
    NSRect(origin: .zero, size: size).fill()

    drawText(title, x: 36, y: 30, width: 560, fontSize: 30, weight: .bold, color: color(22, 28, 38))
    drawText(subtitle, x: 38, y: 72, width: 620, fontSize: 15, weight: .medium, color: color(88, 98, 113))

    drawDemoPanel(x: 36, y: 120, width: 270, height: 390, title: "App screenshot", highlighted: highlightLeft)
    drawDemoPanel(x: 326, y: 120, width: 270, height: 390, title: "Figma reference", highlighted: highlightRight)

    color(255, 255, 255).setFill()
    NSBezierPath(roundedRect: NSRect(x: 616, y: 120, width: 308, height: 390), xRadius: 12, yRadius: 12).fill()
    color(216, 223, 232).setStroke()
    NSBezierPath(roundedRect: NSRect(x: 616, y: 120, width: 308, height: 390), xRadius: 12, yRadius: 12).stroke()

    if showReport {
        drawText("## Summary", x: 640, y: 150, width: 250, fontSize: 18, weight: .bold, color: color(22, 28, 38))
        drawText("Found 2 spacing issues and 3 color mismatches.", x: 640, y: 184, width: 240, fontSize: 14, weight: .regular, color: color(71, 81, 96))
        drawText("## Spacing Findings", x: 640, y: 242, width: 250, fontSize: 16, weight: .bold, color: color(22, 28, 38))
        drawText("- Top margin: app is about 34 px larger.", x: 640, y: 274, width: 240, fontSize: 13, weight: .regular, color: color(71, 81, 96))
        drawText("## Color Findings", x: 640, y: 330, width: 250, fontSize: 16, weight: .bold, color: color(22, 28, 38))
        drawText("- CTA sampled #149775 vs #295BFF.", x: 640, y: 362, width: 240, fontSize: 13, weight: .regular, color: color(71, 81, 96))
    } else {
        drawText("# Visual QA Report", x: 640, y: 150, width: 250, fontSize: 18, weight: .bold, color: color(22, 28, 38))
        drawText("Load both screenshots, then run Compare.", x: 640, y: 184, width: 240, fontSize: 14, weight: .regular, color: color(112, 122, 137))
    }

    image.unlockFocus()
    return image
}

func drawDemoPanel(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, title: String, highlighted: Bool) {
    NSColor.white.setFill()
    let panel = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: width, height: height), xRadius: 12, yRadius: 12)
    panel.fill()

    (highlighted ? color(41, 91, 255) : color(216, 223, 232)).setStroke()
    panel.lineWidth = highlighted ? 4 : 1
    panel.stroke()

    drawText(title, x: x + 18, y: y + 18, width: width - 36, fontSize: 16, weight: .semibold, color: color(22, 28, 38))
    color(240, 243, 248).setFill()
    NSBezierPath(roundedRect: NSRect(x: x + 42, y: y + 68, width: width - 84, height: height - 112), xRadius: 24, yRadius: 24).fill()
    color(31, 42, 58).setFill()
    NSBezierPath(roundedRect: NSRect(x: x + 62, y: y + 112, width: width - 124, height: 34), xRadius: 10, yRadius: 10).fill()
    color(203, 213, 225).setFill()
    NSBezierPath(roundedRect: NSRect(x: x + 62, y: y + 174, width: width - 124, height: 112), xRadius: 16, yRadius: 16).fill()
}
