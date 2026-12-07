//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

struct SeedSigning {
    let profile: URL
    let container: String
    let appID: String
    let teamID: String
    let bundleID: String

    init(profile: URL, container: String) throws(SeedSigningError) {
        let profilePlist: Any
        do {
            let security = Process()
            security.executableURL = URL(fileURLWithPath: "/usr/bin/security")
            security.arguments = ["cms", "-D", "-i", profile.path]

            let profileData = try security.runAndWait(capture: true)
            profilePlist = try PropertyListSerialization.propertyList(from: profileData, options: [], format: nil)
        } catch {
            throw .profileReadFailed(error)
        }

        guard let profileValues = profilePlist as? [String: Any], let entitlements = profileValues["Entitlements"] as? [String: Any] else {
            throw .missingEntitlements
        }
        guard let appID = entitlements["com.apple.application-identifier"] as? String, !appID.contains("*") else {
            throw .invalidProvisioningProfile
        }
        guard let teamID = entitlements["com.apple.developer.team-identifier"] as? String, !teamID.isEmpty else {
            throw .invalidProvisioningProfile
        }

        let appIDParts = appID.split(
            separator: ".",
            maxSplits: 1,
            omittingEmptySubsequences: false
        )

        guard appIDParts.count == 2, appIDParts.allSatisfy({ !$0.isEmpty }) else {
            throw .invalidProvisioningProfile
        }
        guard let containers = entitlements["com.apple.developer.icloud-container-identifiers"] as? [String], containers.contains(container) else {
            throw .invalidCloudKitProfile(container: container)
        }
        guard let environments = entitlements.strings(for: "com.apple.developer.icloud-container-environment"), environments.contains("Development") else {
            throw .invalidCloudKitProfile(container: container)
        }
        guard let services = entitlements.strings(for: "com.apple.developer.icloud-services"), services.contains("CloudKit") || services.contains("*") else {
            throw .invalidCloudKitProfile(container: container)
        }

        self.profile = profile
        self.container = container
        self.appID = appID
        self.teamID = teamID
        self.bundleID = String(appIDParts[1])
    }
}

enum SeedSigningError: LocalizedError {
    case profileReadFailed(any Error)
    case missingEntitlements
    case invalidProvisioningProfile
    case invalidCloudKitProfile(container: String)

    var errorDescription: String? {
        switch self {
        case .profileReadFailed(let error):
            error.localizedDescription
        case .missingEntitlements:
            "The provisioning profile has no entitlements."
        case .invalidProvisioningProfile:
            "The provisioning profile must specify an explicit macOS app and team identifier."
        case .invalidCloudKitProfile(let container):
            "The profile must permit CloudKit Development for \(container)."
        }
    }
}

extension Dictionary where Key == String, Value == Any {
    fileprivate func strings(for key: String) -> [String]? {
        switch self[key] {
        case let values as [String]:
            values
        case let value as String:
            [value]
        default:
            nil
        }
    }
}
