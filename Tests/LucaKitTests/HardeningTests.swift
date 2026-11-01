// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
// If a copy of the MPL was not distributed with this file, You can obtain one at
// https://mozilla.org/MPL/2.0/.

import Foundation
import Testing
@testable import LucaKit

// Malformed game files must fail cleanly: no traps or runaway allocations.

@Test func lzwOutputStopsAtThePicturesSize() throws {
    // One block whose codes each name the entry just made, so every string is one longer
    // than the last: 4000 codes would inflate to about 8 MB.
    let codes = [0] + (0..<3999).map { 256 + $0 }
    var d: [UInt8] = [1, 0, 0, 0]
    for v in [codes.count, 0] { d += [UInt8(v & 0xFF), UInt8(v >> 8 & 0xFF), UInt8(v >> 16 & 0xFF), 0] }
    for c in codes { d += [UInt8(c & 0xFF), UInt8(c >> 8)] }
    let out = try CZImage.lzw16(d, from: 0, limit: 64)
    #expect(out.count >= 64 && out.count < 10_000)
}

@Test func expressionsSurviveHostileInput() {
    func eval(_ s: String) -> Int { LucaExpression.evaluate(s, variables: { $0 == 1 ? Int.min : 0 }) }
    #expect(eval("#1 / -1") == Int.min)
    #expect(eval("#1 % -1") == 0)
    #expect(eval("-#1") == Int.min)
    _ = eval(String(repeating: "9", count: 100))
    _ = eval(String(repeating: "(", count: 100_000))
    _ = eval(String(repeating: "-", count: 100_000) + "1")
    #expect(eval("(2+3)*4") == 20)
}

@Test func webmLacingThatRunsOutGivesNoTrap() throws {
    let ebml: [UInt8] = [0x1A, 0x45, 0xDF, 0xA3, 0x80]
    // EBML lacing of a single frame; Xiph lacing with no room for its count; EBML lacing
    // whose size differences overflow.
    let blocks: [[UInt8]] = [
        [0xA3, 0x86, 0x81, 0x00, 0x00, 0x06, 0x00, 0xAA],
        [0xA3, 0x84, 0x81, 0x00, 0x00, 0x02],
        [0xA3, 0x9A, 0x81, 0x00, 0x00, 0x06, 0x03, 0x81]
            + [0x01, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFE] + [0x01, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFE] + [0xAA, 0xBB],
    ]
    for block in blocks {
        let webm = try WebM(data: Data(ebml + block))
        #expect(webm.frames.allSatisfy { $0.data.count <= block.count })
    }
}

@Test func oggPagesSplitLongPackets() {
    var ogg = OggWriter(serial: 1)
    ogg.page([ArraySlice(repeating: 7, count: 70_000)], granule: 5, eos: true)
    let pages = (0..<(ogg.bytes.count - 3)).filter { ogg.bytes[$0..<($0 + 4)].elementsEqual("OggS".utf8) }
    #expect(pages.count == 2)
    #expect(ogg.bytes[pages[1] + 5] & 1 == 1) // continued
}

@Test func patchNamesStayInTheirFolder() {
    #expect(LucaGame.looseFileName("BG001A") == "BG001A")
    for name in ["", ".", "..", "../secret", "a/b", "a\\b", "a\0b"] { #expect(LucaGame.looseFileName(name) == nil) }
}
