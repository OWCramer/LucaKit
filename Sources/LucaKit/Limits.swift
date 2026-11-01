// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
// If a copy of the MPL was not distributed with this file, You can obtain one at
// https://mozilla.org/MPL/2.0/.

/// Bounds on what game files can make the readers allocate or do. Archives and patches are
/// untrusted: sizes, counts and depths read from them are checked against these before
/// anything is reserved, so a few bytes can't ask for gigabytes or trap on overflow.
enum Limits {
    /// The most one decoded picture may take (256 MiB: a 3840×2160 RGBA picture is 33 MB).
    static let allocation = 256 << 20
    /// How deep expressions may nest (parentheses, unary operators).
    static let expressionDepth = 200
    /// How deep script calls (`gosub`, `farcall`) may nest.
    static let callDepth = 256

    /// `width × height × 4`, or nil when either is negative or the buffer would pass
    /// `allocation`.
    static func rgbaBytes(_ width: Int, _ height: Int) -> Int? {
        guard width >= 0, height >= 0 else { return nil }
        let (pixels, o1) = width.multipliedReportingOverflow(by: height)
        let (bytes, o2) = pixels.multipliedReportingOverflow(by: 4)
        guard !o1, !o2, bytes <= allocation else { return nil }
        return bytes
    }

    /// `a + b`, or nil on overflow.
    static func sum(_ a: Int, _ b: Int) -> Int? {
        let (s, overflow) = a.addingReportingOverflow(b)
        return overflow ? nil : s
    }
}
