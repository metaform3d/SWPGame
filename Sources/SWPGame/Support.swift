import Jynx

extension Random {
    /// Within `range` either side of `value`.
    func spread(_ value: Float, _ range: Float) -> Float {
        self.range(value - range, value + range)
    }

    /// An element of a list that isn't empty, more often one near the start.
    func biasedChoice<Element>(from list: [Element]) -> Element {
        let a = uniform()
        return list[Int(a * a * Float(list.count))]
    }
}

struct CubicBezier {
    var p0 = Vec2.zero
    var p1 = Vec2.zero
    var p2 = Vec2.zero
    var p3 = Vec2.zero

    func point(at t: Float) -> Vec2 {
        let k = 1 - t
        return k * k * k * p0 + 3 * k * k * t * p1 + 3 * k * t * t * p2 + t * t * t * p3
    }
}

/// Flickering colours for the laser and what it burns: mostly near white.
let laserColors: [Color] = [
    0xFFFFFF,
    0xFFEEFF, 0xEEFFFF, 0xFFFFEE,
    0xFF22BB, 0x22BBFF, 0xBBFF22, 0xFFBB22, 0x22FFBB, 0xBB22FF,
].map { Color(hex: $0) }
