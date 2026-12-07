//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

extension SeedSigning {
    func signApp(binaries: URL, root: URL, identity: String) throws -> URL {
        let buildDirectory = root.appending(path: ".build/scout-seed.\(UUID().uuidString)")
        let app = buildDirectory.appending(path: "ScoutSeed.app")
        let contents = app.appending(path: "Contents")
        let macOS = contents.appending(path: "MacOS")
        let resources = contents.appending(path: "Resources")
        let executable = macOS.appending(path: "scout-seed")

        try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: binaries.appending(path: "scout-seed"), to: executable)
        try FileManager.default.copyItem(at: profile, to: contents.appending(path: "embedded.provisionprofile"))

        let binaryDirectoryEntries = try FileManager.default.contentsOfDirectory(
            at: binaries,
            includingPropertiesForKeys: [.isDirectoryKey]
        )

        for resource in binaryDirectoryEntries where resource.pathExtension == "bundle" {
            if try resource.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true {
                try FileManager.default.copyItem(at: resource, to: resources.appending(path: resource.lastPathComponent))
            }
        }

        try contents.appending(path: "Info.plist").writePlist([
            "CFBundleIdentifier": bundleID,
            "CFBundleExecutable": "scout-seed",
            "CFBundlePackageType": "APPL",
            "CFBundleName": "ScoutSeed",
        ])

        let signingPlist = buildDirectory.appending(path: "entitlements.plist")

        defer {
            try? FileManager.default.removeItem(at: signingPlist)
        }

        try signingPlist.writePlist([
            "com.apple.application-identifier": appID,
            "com.apple.developer.team-identifier": teamID,
            "com.apple.developer.icloud-container-identifiers": [container],
            "com.apple.developer.icloud-container-environment": "Development",
            "com.apple.developer.icloud-services": ["CloudKit"],
        ])

        let codesign = URL(fileURLWithPath: "/usr/bin/codesign")

        let sign = Process()
        sign.executableURL = codesign
        sign.arguments = ["--force", "--sign", identity, "--entitlements", signingPlist.path, app.path]
        try sign.runAndWait()

        let verify = Process()
        verify.executableURL = codesign
        verify.arguments = ["--verify", "--strict", app.path]
        try verify.runAndWait()

        return executable
    }
}

extension URL {
    fileprivate func writePlist(_ contents: [String: Any]) throws {
        try PropertyListSerialization.data(
            fromPropertyList: contents,
            format: .xml,
            options: 0
        )
        .write(to: self)
    }
}
