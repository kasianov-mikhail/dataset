//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

struct BuildConfiguration {
    let profile: URL
    let identity: String

    init(environment: [String: String]) throws {
        guard let profilePath = environment["SCOUT_SEED_PROFILE"], !profilePath.isEmpty else {
            throw BuildError(message: "Set SCOUT_SEED_PROFILE.")
        }
        guard let identity = environment["SCOUT_SEED_IDENTITY"], !identity.isEmpty else {
            throw BuildError(message: "Set SCOUT_SEED_IDENTITY.")
        }

        self.profile = URL(fileURLWithPath: profilePath)
        self.identity = identity
    }
}
