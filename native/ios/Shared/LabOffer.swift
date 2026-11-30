import Foundation

struct LabOffer {
    let cents: Int
    let mileTenths: Int
    let minutes: Int

    var lines: [String] {
        ["DoorDash", String(format: "$%d.%02d guaranteed", cents / 100, cents % 100),
         "Total \(mileTenths / 10).\(mileTenths % 10) mi", "Total \(minutes) min"]
    }

    static func generate<R: RandomNumberGenerator>(using rng: inout R) -> [Self] {
        (0..<6).map { index in
            let cents = Int.random(in: index.isMultiple(of: 2) ? 2700...3950 : 410...790, using: &rng)
            return Self(cents: cents, mileTenths: Int.random(in: 44...89, using: &rng),
                        minutes: Int.random(in: 24...42, using: &rng))
        }
    }
}
