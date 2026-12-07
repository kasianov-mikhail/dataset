//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation

private let usage = """
    Usage: swift run scout-seed build <CloudKit Development container>
    Set SCOUT_SEED_PROFILE and SCOUT_SEED_IDENTITY.
    """

extension ScoutSeed {
    static func build(_ arguments: ArraySlice<String>) throws {
        if arguments == ["--help"] || arguments == ["-h"] {
            print(usage)
            return
        }

        guard arguments.count == 1, let container = arguments.first, !container.isEmpty else {
            throw BuildError(message: usage)
        }

        let configuration = try BuildConfiguration(environment: ProcessInfo.processInfo.environment)
        try configuration.build(container: container)
    }
}
