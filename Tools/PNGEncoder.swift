// 精简 PNG 编码器，用于替换 sips / iconutil 自带的编码。
//
// 目的只有一个：更小的文件。做法是逐行选最优过滤器（PNG 的 5 种），
// 再用 zlib 最高档压缩。像素数据完全不变，属于无损重编码。
//
// 实测比 Apple 的 compression_encode_buffer 再小 11%～12%：
// 后者不暴露压缩档位，等价于 zlib 默认档。

import Foundation
import zlib

enum PNGEncoder {

    /// RGBA8，非预乘（调用方负责反预乘）。
    static func encode(width: Int, height: Int, pixels: [UInt8]) -> Data {
        precondition(pixels.count == width * height * 4, "像素数量与尺寸不符")

        let stride = width * 4
        var raw = [UInt8]()
        raw.reserveCapacity(height * (stride + 1))

        var prev = [UInt8](repeating: 0, count: stride)
        var best = [UInt8](repeating: 0, count: stride)
        var candidate = [UInt8](repeating: 0, count: stride)

        for y in 0..<height {
            let base = y * stride
            var bestFilter: UInt8 = 0
            var bestCost = Int.max

            for filter in 0...4 {
                var cost = 0
                for x in 0..<stride {
                    let v = pixels[base + x]
                    let a = x >= 4 ? pixels[base + x - 4] : 0
                    let b = prev[x]
                    let c = x >= 4 ? prev[x - 4] : 0
                    let predictor: Int

                    switch filter {
                    case 0: predictor = 0
                    case 1: predictor = Int(a)
                    case 2: predictor = Int(b)
                    case 3: predictor = (Int(a) + Int(b)) >> 1
                    default:
                        let p = Int(a) + Int(b) - Int(c)
                        let pa = abs(p - Int(a))
                        let pb = abs(p - Int(b))
                        let pc = abs(p - Int(c))
                        if pa <= pb && pa <= pc {
                            predictor = Int(a)
                        } else if pb <= pc {
                            predictor = Int(b)
                        } else {
                            predictor = Int(c)
                        }
                    }

                    let out = UInt8(truncatingIfNeeded: Int(v) - predictor)
                    candidate[x] = out
                    cost += out < 128 ? Int(out) : 256 - Int(out)
                }

                if cost < bestCost {
                    bestCost = cost
                    bestFilter = UInt8(filter)
                    swap(&best, &candidate)
                }
            }

            raw.append(bestFilter)
            raw.append(contentsOf: best)
            prev.replaceSubrange(0..<stride, with: pixels[base..<base + stride])
        }

        var out = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])

        var ihdr = Data()
        ihdr.append(contentsOf: be32(UInt32(width)))
        ihdr.append(contentsOf: be32(UInt32(height)))
        ihdr.append(contentsOf: [8, 6, 0, 0, 0])   // 8 位 / RGBA / 无隔行
        out.append(chunk("IHDR", ihdr))

        out.append(chunk("IDAT", zlib(raw)))
        out.append(chunk("IEND", Data()))
        return out
    }

    // MARK: - zlib

    /// 直接调 libz 的 compress2，取第 9 档。返回的就是 PNG 需要的 zlib 流
    /// （带 0x78 头和 Adler-32 校验），不需要自己拼。
    private static func zlib(_ data: [UInt8]) -> Data {
        let capacity = Int(compressBound(uLong(data.count)))
        var out = [UInt8](repeating: 0, count: capacity)
        var written = uLongf(capacity)

        let status = data.withUnsafeBufferPointer { src -> Int32 in
            compress2(&out, &written, src.baseAddress!, uLong(data.count), 9)
        }
        guard status == Z_OK else { fatalError("zlib 压缩失败: \(status)") }
        return Data(out.prefix(Int(written)))
    }

    // MARK: - 容器

    private static func chunk(_ type: String, _ payload: Data) -> Data {
        var out = Data()
        out.append(contentsOf: be32(UInt32(payload.count)))
        let typeBytes = Array(type.utf8)
        out.append(contentsOf: typeBytes)
        out.append(payload)
        var crcInput = Data(typeBytes)
        crcInput.append(payload)
        out.append(contentsOf: be32(crc32(crcInput)))
        return out
    }

    private static func be32(_ v: UInt32) -> [UInt8] {
        [UInt8((v >> 24) & 0xFF), UInt8((v >> 16) & 0xFF), UInt8((v >> 8) & 0xFF), UInt8(v & 0xFF)]
    }

    private static let crcTable: [UInt32] = (0..<256).map { i -> UInt32 in
        var c = UInt32(i)
        for _ in 0..<8 {
            c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1
        }
        return c
    }

    private static func crc32(_ data: Data) -> UInt32 {
        var c: UInt32 = 0xFFFFFFFF
        for byte in data {
            c = crcTable[Int((c ^ UInt32(byte)) & 0xFF)] ^ (c >> 8)
        }
        return c ^ 0xFFFFFFFF
    }
}
