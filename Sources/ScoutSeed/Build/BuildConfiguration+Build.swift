//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

extension BuildConfiguration {
    func build(container: String) throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let scratch = root.appending(path: ".build/signed-seed")
        let swiftBuild = ["--sdk", "macosx", "swift", "build", "--package-path", root.path, "--scratch-path", scratch.path, "--build-system", "native", "-c", "release"]

        let build = Process()
        build.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        build.arguments = swiftBuild + ["--product", "scout-seed"]
        try build.runAndWait()

        let showBinPath = Process()
        showBinPath.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        showBinPath.arguments = swiftBuild + ["--show-bin-path"]
        let pathData = try showBinPath.runAndWait(capture: true)

        let binaryPath = String(
            decoding: pathData,
            as: UTF8.self
        )
        .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !binaryPath.isEmpty else {
            throw BuildError(message: "SwiftPM did not return the executable directory.")
        }

        let binaries = URL(fileURLWithPath: binaryPath, isDirectory: true)
        let signing = try SeedSigning(profile: profile, container: container)

        let executable = try signing.signApp(
            binaries: binaries,
            root: root,
            identity: identity
        )

        print("Built \(executable.path)")
    }
}

struct BuildError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
