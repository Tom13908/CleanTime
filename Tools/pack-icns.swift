// 把若干 PNG 打包成 .icns。
//
// 不用 iconutil：它会重新编码 PNG，把已经压好的图重新吹大
// （实测 1024 那张从 380 KB 回到 574 KB）。
// 这里只做容器拼接，PNG 字节原样写入。
//
// 用法: pack-icns <输出.icns> <png...>

import Foundation

let args = Array(CommandLine.arguments.dropFirst())
guard args.count >= 2 else {
    FileHandle.standardError.write(Data("用法: pack-icns <输出.icns> <png...>\n".utf8))
    exit(1)
}

let outputPath = args[0]

/// 图标槽位。键是像素边长。macOS 按像素尺寸取用，槽位名只需合法。
let slotTypes: [Int: String] = [
    16: "icp4",
    32: "icp5",
    64: "ic12",     // 32pt @2x
    128: "ic07",
    256: "ic08",
    512: "ic09",
    1024: "ic10"
]

func pixelSize(of data: Data) -> Int? {
    let signature: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
    guard data.count > 24, Array(data.prefix(8)) == signature else { return nil }
    let width = data[16..<20].reduce(0) { $0 << 8 | Int($1) }
    let height = data[20..<24].reduce(0) { $0 << 8 | Int($1) }
    guard width == height else { return nil }
    return width
}

struct Entry {
    let type: String
    let payload: Data
}

var entries: [Entry] = []
var seen: Set<String> = []
var totalBits = 0

for path in args.dropFirst() {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else {
        FileHandle.standardError.write(Data("读不到 \(path)\n".utf8))
        exit(1)
    }
    guard let size = pixelSize(of: data), let type = slotTypes[size] else {
        FileHandle.standardError.write(Data("跳过 \(path)：不是方形的 RGBA PNG，或尺寸不在槽位表里\n".utf8))
        continue
    }
    guard !seen.contains(type) else { continue }
    seen.insert(type)
    entries.append(Entry(type: type, payload: data))
    totalBits += data.count
}

guard !entries.isEmpty else {
    FileHandle.standardError.write(Data("没有可打包的图标\n".utf8))
    exit(1)
}

entries.sort { $0.type < $1.type }

var body = Data()
for entry in entries {
    body.append(contentsOf: Array(entry.type.utf8))
    let length = UInt32(8 + entry.payload.count)
    body.append(contentsOf: [
        UInt8((length >> 24) & 0xFF), UInt8((length >> 16) & 0xFF),
        UInt8((length >> 8) & 0xFF), UInt8(length & 0xFF)
    ])
    body.append(entry.payload)
}

var out = Data("icns".utf8)
let total = UInt32(8 + body.count)
out.append(contentsOf: [
    UInt8((total >> 24) & 0xFF), UInt8((total >> 16) & 0xFF),
    UInt8((total >> 8) & 0xFF), UInt8(total & 0xFF)
])
out.append(body)
try out.write(to: URL(fileURLWithPath: outputPath))
print("wrote \(outputPath)  \(entries.count) 个尺寸  \(String(format: "%.1f", Double(total) / 1024)) KB")
