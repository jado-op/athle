// Browser: the page calls the exported functions and nothing runs on its own.
// Linux (parity check): one request per line on stdin, "<name>\t<json>" or "file\t<call>\t<name>\t<path>", one answer per line.
#if !os(WASI)
import Foundation
while let line = readLine() {
    let part = line.split(separator: "\t", maxSplits: 3).map(String.init)
    do {
        if part[0] == "file" {
            let body = try Data(contentsOf: URL(fileURLWithPath: part[3]))
            let head = part[1] == "pack" ? Data("{\"name\":\"\(part[2])\"}\n".utf8) : Data()
            print(String(decoding: try Engine.shared.call(part[1], head + body), as: UTF8.self))
        } else { print(String(decoding: try Engine.shared.call(part[0], Data(part[1].utf8)), as: UTF8.self)) }
    } catch { print("{\"error\":\"\(part[0])\"}") }
}
#endif
