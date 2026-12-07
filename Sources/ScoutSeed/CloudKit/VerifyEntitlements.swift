//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Security

func verifyEntitlements(containerID: String) throws {
    let failure = SeedError.missingDevelopmentEntitlements(containerID: containerID)
    guard let task = SecTaskCreateFromSelf(nil) else {
        throw failure
    }

    let containers = SecTaskCopyValueForEntitlement(task, "com.apple.developer.icloud-container-identifiers" as CFString, nil) as? [String]
    guard containers?.contains(containerID) == true else {
        throw failure
    }

    let environment = SecTaskCopyValueForEntitlement(task, "com.apple.developer.icloud-container-environment" as CFString, nil) as? String
    guard environment == "Development" else {
        throw failure
    }
}
