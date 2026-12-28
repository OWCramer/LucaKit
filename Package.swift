// swift-tools-version: 6.0
// This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
// If a copy of the MPL was not distributed with this file, You can obtain one at
// https://mozilla.org/MPL/2.0/.

import Foundation
import PackageDescription

// The built library, from this version's GitHub release. A build of your own in Vendor/
// (see README) is used instead when it's there.
func builtLibrary(_ name: String, version: String, checksum: String) -> Target {
    if FileManager.default.fileExists(atPath: "\(Context.packageDirectory)/Vendor/\(name).xcframework") {
        return .binaryTarget(name: name, path: "Vendor/\(name).xcframework")
    }
    return .binaryTarget(
        name: name, url: "https://github.com/OWCramer/LucaKit/releases/download/\(version)/\(name).xcframework.zip",
        checksum: checksum)
}

let package = Package(
    name: "LucaKit",
    platforms: [.iOS(.v18), .macOS(.v15), .tvOS(.v18)],
    products: [
        .library(name: "LucaKit", targets: ["LucaKit"]),
        .executable(name: "luca-cli", targets: ["luca-cli"]),
    ],
    targets: [
        // libvpx's VP9 decoder (module CVPX) comes along, for the app to decode the games' movies.
        .target(name: "LucaKit", dependencies: [.target(name: "ShioriVPX", condition: .when(platforms: [.iOS, .tvOS]))]),
        // Written by the Release workflow.
        builtLibrary("ShioriVPX",
                     version: "0.1.3",
                     checksum: "0000000000000000000000000000000000000000000000000000000000000000"),
        // Developer tool: lists archives, dumps scripts and exports images from the Mac.
        .executableTarget(name: "luca-cli", dependencies: ["LucaKit"]),
        .testTarget(name: "LucaKitTests", dependencies: ["LucaKit"]),
    ]
)
