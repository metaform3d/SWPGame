import Jynx

struct Egg {
    enum Mode {
        case rest
        /// Chosen by a grabber that hasn't reached it yet.
        case lock
        case grab
        case fall
        case stolen
    }

    static let dropSpeed: Float = 35
    static let baseY = Game.height - 12

    let x: Float
    var y = Egg.baseY
    var mode = Mode.rest
}

struct EggControl {
    static let count = 8

    private(set) var eggs = (0..<count).map { Egg(x: eggX($0)) }

    static func eggX(_ index: Int) -> Float {
        Float(index) * 160 + 80
    }

    var aliveCount: Int {
        eggs.count { $0.mode != .stolen }
    }

    /// Locks a random egg that is at rest. It gives up after a few tries, so may return nil
    /// even if there is one.
    mutating func select(_ random: Random) -> Int? {
        for _ in 0..<6 {
            let k = random.integer(eggs.count)
            if eggs[k].mode == .rest {
                eggs[k].mode = .lock
                return k
            }
        }
        return nil
    }

    mutating func raise(_ index: Int, to y: Float) {
        eggs[index].mode = .grab
        eggs[index].y = y
    }

    mutating func release(_ index: Int) {
        eggs[index].mode = .fall
    }

    mutating func steal(_ index: Int) {
        eggs[index].mode = .stolen
    }

    mutating func update(_ delta: Float) {
        for i in eggs.indices where eggs[i].mode == .fall {
            eggs[i].y += Egg.dropSpeed * delta
            if eggs[i].y > Egg.baseY {
                eggs[i].y = Egg.baseY
                eggs[i].mode = .rest
            }
        }
    }
}
