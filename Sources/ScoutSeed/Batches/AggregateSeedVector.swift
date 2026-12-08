//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

struct AggregateSeedVector {
    let group: String
    let shard: Int
    let hours: [Int: Double]

    var storeInput: (group: String, shard: Int, hours: [Int: Double]) {
        (group, shard, hours)
    }

    func partition(in parts: Int) -> UInt64 {
        group.utf8.reduce(UInt64(0)) { $0 &* 31 &+ UInt64($1) } % UInt64(parts)
    }
}
