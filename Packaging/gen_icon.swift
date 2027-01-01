import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// 生成 1024x1024 应用图标：渐变圆角底 + 剪贴板
let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(
    data: nil, width: size, height: size,
    bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

// 渐变圆角背景
let background = CGPath(
    roundedRect: CGRect(x: 0, y: 0, width: size, height: size),
    cornerWidth: 230, cornerHeight: 230, transform: nil)
ctx.saveGState()
ctx.addPath(background)
ctx.clip()
let gradient = CGGradient(
    colorsSpace: nil,
    colors: [
        CGColor(red: 0.28, green: 0.34, blue: 0.95, alpha: 1),
        CGColor(red: 0.10, green: 0.73, blue: 0.62, alpha: 1),
    ] as CFArray,
    locations: [0, 1])!
ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 1024, y: 1024), options: [])
ctx.restoreGState()

// 剪贴板板体
let board = CGPath(
    roundedRect: CGRect(x: 232, y: 172, width: 560, height: 680),
    cornerWidth: 60, cornerHeight: 60, transform: nil)
ctx.setFillColor(CGColor(red: 0.98, green: 0.98, blue: 0.98, alpha: 1))
ctx.addPath(board)
ctx.fillPath()

// 顶部金属夹
let clip = CGPath(
    roundedRect: CGRect(x: 392, y: 792, width: 240, height: 96),
    cornerWidth: 40, cornerHeight: 40, transform: nil)
ctx.setFillColor(CGColor(red: 0.55, green: 0.58, blue: 0.64, alpha: 1))
ctx.addPath(clip)
ctx.fillPath()

// 板上的内容行
ctx.setFillColor(CGColor(red: 0.35, green: 0.40, blue: 0.95, alpha: 1))
for i in 0..<4 {
    let width: CGFloat = i == 3 ? 200 : 360
    let line = CGPath(
        roundedRect: CGRect(x: 332, y: 640 - CGFloat(i) * 110, width: width, height: 44),
        cornerWidth: 22, cornerHeight: 22, transform: nil)
    ctx.addPath(line)
    ctx.fillPath()
}

let image = ctx.makeImage()!
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/tmp/icon1024.png"
let url = URL(fileURLWithPath: output) as CFURL
let destination = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(destination, image, nil)
CGImageDestinationFinalize(destination)
print("icon written: \(output)")
