// 生成 App 图标 PNG。绘制坐标固定在 1024 的设计稿里，输出尺寸可调。
// 用法: make-icon <输出路径> [像素边长，默认 1024]
//
// 每个尺寸都按目标像素直接绘制，不从 1024 缩小。好处是小尺寸线条更实，
// 并且没有重采样噪点，PNG 也小得多。
//
// 全部用 CoreGraphics 绘制。不走 NSBezierPath / NSGraphicsContext，
// 那套在手动翻转 CTM 之后会二次变换，坐标尺度不可控。

import AppKit

// MARK: - 工具

func rgb(_ hex: String, _ alpha: CGFloat = 1) -> CGColor {
    let raw = hex.replacingOccurrences(of: "#", with: "")
    var value: UInt64 = 0
    Scanner(string: raw).scanHexInt64(&value)
    return CGColor(
        srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
        green: CGFloat((value >> 8) & 0xFF) / 255,
        blue: CGFloat(value & 0xFF) / 255,
        alpha: alpha
    )
}

let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

func gradient(_ colors: [String]) -> CGGradient {
    CGGradient(colorsSpace: colorSpace,
               colors: colors.map { rgb($0) } as CFArray,
               locations: nil)!
}

/// 四角星，腰部内收
func sparklePath(center: CGPoint, radius r: CGFloat) -> CGPath {
    let p = CGMutablePath()
    let c = r * 0.14
    p.move(to: CGPoint(x: center.x, y: center.y - r))
    p.addCurve(to: CGPoint(x: center.x + r, y: center.y),
               control1: CGPoint(x: center.x + c, y: center.y - c),
               control2: CGPoint(x: center.x + c, y: center.y - c))
    p.addCurve(to: CGPoint(x: center.x, y: center.y + r),
               control1: CGPoint(x: center.x + c, y: center.y + c),
               control2: CGPoint(x: center.x + c, y: center.y + c))
    p.addCurve(to: CGPoint(x: center.x - r, y: center.y),
               control1: CGPoint(x: center.x - c, y: center.y + c),
               control2: CGPoint(x: center.x - c, y: center.y + c))
    p.addCurve(to: CGPoint(x: center.x, y: center.y - r),
               control1: CGPoint(x: center.x - c, y: center.y - c),
               control2: CGPoint(x: center.x - c, y: center.y - c))
    p.closeSubpath()
    return p
}

func fill(_ ctx: CGContext, _ path: CGPath, with color: CGColor) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setFillColor(color)
    ctx.fillPath()
    ctx.restoreGState()
}

func fillGradient(_ ctx: CGContext, _ path: CGPath,
                  colors: [String], from: CGPoint, to: CGPoint) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    ctx.drawLinearGradient(gradient(colors), start: from, end: to, options: [])
    ctx.restoreGState()
}

// MARK: - 画布
// 翻转成左上原点、y 向下，所有坐标按视觉方向书写

let designSize: CGFloat = 1024
let pixelSize = CommandLine.arguments.count > 2 ? (Int(CommandLine.arguments[2]) ?? 1024) : 1024
let S = CGFloat(pixelSize)

guard let ctx = CGContext(data: nil,
                          width: pixelSize, height: pixelSize,
                          bitsPerComponent: 8, bytesPerRow: 0,
                          space: colorSpace,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    fatalError("无法创建画布")
}

ctx.setShouldAntialias(true)
ctx.translateBy(x: 0, y: S)
ctx.scaleBy(x: 1, y: -1)
ctx.scaleBy(x: S / designSize, y: S / designSize)

// MARK: - 背景

let plateRect = CGRect(x: 100, y: 100, width: 824, height: 824)
let plate = CGPath(roundedRect: plateRect, cornerWidth: 185, cornerHeight: 185, transform: nil)

fillGradient(ctx, plate,
             colors: ["#CDF2FF", "#93DDF7", "#4FC6ED"],
             from: CGPoint(x: 140, y: 140),
             to: CGPoint(x: 890, y: 890))

// 左上柔光
ctx.saveGState()
ctx.addPath(plate)
ctx.clip()
let glow = CGGradient(colorsSpace: colorSpace,
                      colors: [CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.55),
                               CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0)] as CFArray,
                      locations: [0, 1])!
ctx.drawRadialGradient(glow,
                       startCenter: CGPoint(x: 260, y: 260), startRadius: 0,
                       endCenter: CGPoint(x: 260, y: 260), endRadius: 560,
                       options: [])
ctx.restoreGState()

// 内边缘高光
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: plateRect.insetBy(dx: 2, dy: 2),
                   cornerWidth: 183, cornerHeight: 183, transform: nil))
ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.30))
ctx.setLineWidth(3)
ctx.strokePath()
ctx.restoreGState()

// MARK: - 擦拭轨迹

ctx.saveGState()
ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.55))
ctx.setLineWidth(14)
ctx.setLineCap(.round)
for i in 0..<3 {
    let o = CGFloat(i) * 32
    ctx.move(to: CGPoint(x: 168 + o, y: 310))
    ctx.addLine(to: CGPoint(x: 268 + o, y: 210))
}
ctx.strokePath()
ctx.restoreGState()

// MARK: - MacBook
// 屏幕水平居中：画布 100...924，中心 512，屏宽 440 即 292...732

// 键盘面，正面视角下的梯形，上窄下宽
let deck = CGMutablePath()
deck.move(to: CGPoint(x: 292, y: 620))
deck.addLine(to: CGPoint(x: 732, y: 620))
deck.addLine(to: CGPoint(x: 790, y: 688))
deck.addLine(to: CGPoint(x: 234, y: 688))
deck.closeSubpath()
fillGradient(ctx, deck,
             colors: ["#2C5A76", "#16374A"],
             from: CGPoint(x: 512, y: 620),
             to: CGPoint(x: 512, y: 688))

// 机身前沿
let lip = CGMutablePath()
lip.move(to: CGPoint(x: 234, y: 688))
lip.addLine(to: CGPoint(x: 790, y: 688))
lip.addLine(to: CGPoint(x: 782, y: 702))
lip.addLine(to: CGPoint(x: 242, y: 702))
lip.closeSubpath()
fill(ctx, lip, with: rgb("#10293A"))

// 屏幕
let screenPath = CGPath(roundedRect: CGRect(x: 292, y: 336, width: 440, height: 290),
                        cornerWidth: 26, cornerHeight: 26, transform: nil)
fillGradient(ctx, screenPath,
             colors: ["#4A82A6", "#1B425C"],
             from: CGPoint(x: 292, y: 336),
             to: CGPoint(x: 292, y: 626))

// 摄像头
ctx.saveGState()
ctx.addPath(CGPath(ellipseIn: CGRect(x: 506, y: 347, width: 12, height: 12), transform: nil))
ctx.setFillColor(CGColor(srgbRed: 0.04, green: 0.10, blue: 0.15, alpha: 0.85))
ctx.fillPath()
ctx.restoreGState()

// 屏幕与键盘面的分界
ctx.saveGState()
ctx.setStrokeColor(CGColor(srgbRed: 0.55, green: 0.78, blue: 0.90, alpha: 0.35))
ctx.setLineWidth(3)
ctx.move(to: CGPoint(x: 296, y: 623))
ctx.addLine(to: CGPoint(x: 728, y: 623))
ctx.strokePath()
ctx.restoreGState()

// 玻璃反光
ctx.saveGState()
ctx.addPath(screenPath)
ctx.clip()

let reflection = CGMutablePath()
reflection.move(to: CGPoint(x: 292, y: 503))
reflection.addLine(to: CGPoint(x: 474, y: 336))
reflection.addLine(to: CGPoint(x: 592, y: 336))
reflection.addLine(to: CGPoint(x: 410, y: 503))
reflection.closeSubpath()
fill(ctx, reflection, with: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.15))

let reflection2 = CGMutablePath()
reflection2.move(to: CGPoint(x: 292, y: 586))
reflection2.addLine(to: CGPoint(x: 416, y: 462))
reflection2.addLine(to: CGPoint(x: 474, y: 462))
reflection2.addLine(to: CGPoint(x: 350, y: 586))
reflection2.closeSubpath()
fill(ctx, reflection2, with: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.09))

ctx.restoreGState()

// MARK: - 擦拭布

ctx.saveGState()
ctx.translateBy(x: 700, y: 616)
ctx.rotate(by: -22 * .pi / 180)

let clothRect = CGRect(x: -95, y: -95, width: 190, height: 190)
let clothPath = CGPath(roundedRect: clothRect, cornerWidth: 33, cornerHeight: 33, transform: nil)

// 投影
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: 14),
              blur: 26,
              color: CGColor(srgbRed: 0.05, green: 0.26, blue: 0.38, alpha: 0.42))
fill(ctx, clothPath, with: rgb("#EAF7FF"))
ctx.restoreGState()

fillGradient(ctx, clothPath,
             colors: ["#FFFFFF", "#CFEAF9"],
             from: CGPoint(x: -95, y: -95),
             to: CGPoint(x: 95, y: 95))

// 折痕
ctx.saveGState()
let crease = CGMutablePath()
crease.move(to: CGPoint(x: -69, y: 33))
crease.addCurve(to: CGPoint(x: 43, y: -72),
                control1: CGPoint(x: -22, y: 7),
                control2: CGPoint(x: 13, y: -38))
ctx.addPath(crease)
ctx.setStrokeColor(rgb("#B7D8EB"))
ctx.setLineWidth(7)
ctx.setLineCap(.round)
ctx.strokePath()
ctx.restoreGState()

// 第二条折痕
ctx.saveGState()
let crease2 = CGMutablePath()
crease2.move(to: CGPoint(x: -52, y: 78))
crease2.addCurve(to: CGPoint(x: 62, y: -8),
                 control1: CGPoint(x: -10, y: 56),
                 control2: CGPoint(x: 26, y: 24))
ctx.addPath(crease2)
ctx.setStrokeColor(rgb("#D5E9F5"))
ctx.setLineWidth(5)
ctx.setLineCap(.round)
ctx.strokePath()
ctx.restoreGState()

ctx.restoreGState()

// MARK: - 星星

let starWhite = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
fill(ctx, sparklePath(center: CGPoint(x: 836, y: 292), radius: 46), with: starWhite)
fill(ctx, sparklePath(center: CGPoint(x: 758, y: 232), radius: 17), with: starWhite)

// MARK: - 输出

guard let image = ctx.makeImage() else { fatalError("无法生成图像") }

// 取出 RGBA 字节。CGContext 里是预乘 alpha，PNG 要非预乘，所以边缘像素要除回去。
let width = image.width
let height = image.height
var pixels = [UInt8](repeating: 0, count: width * height * 4)
pixels.withUnsafeMutableBytes { buffer in
    guard let context = CGContext(data: buffer.baseAddress,
                                  width: width, height: height,
                                  bitsPerComponent: 8, bytesPerRow: width * 4,
                                  space: colorSpace,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    context.setBlendMode(.copy)
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
}

for i in stride(from: 0, to: pixels.count, by: 4) {
    let alpha = Int(pixels[i + 3])
    if alpha == 0 {
        pixels[i] = 0
        pixels[i + 1] = 0
        pixels[i + 2] = 0
    } else if alpha < 255 {
        for c in i..<(i + 3) {
            pixels[c] = UInt8(min(255, Int(pixels[c]) * 255 / alpha))
        }
    }
}

let data = PNGEncoder.encode(width: width, height: height, pixels: pixels)

let out = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : FileManager.default.currentDirectoryPath + "/icon.png"
try data.write(to: URL(fileURLWithPath: out))
print("wrote \(out)  \(width)x\(height)  \(String(format: "%.1f", Double(data.count) / 1024)) KB")
