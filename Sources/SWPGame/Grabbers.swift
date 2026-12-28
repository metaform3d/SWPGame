import Jynx

/// An enemy that swoops around, then comes down to take an egg.
struct Grabber {
    enum Mode {
        case inactive
        case swooping
        /// On the last curve before it is above its egg.
        case tracking
        /// Going straight down to its egg.
        case locked
        /// Going up with its egg.
        case grabbed
    }

    static let dt: Float = 0.2
    static let baseHealth: Float = 3.5
    static let descendSpeed: Float = 40
    /// It climbs with an egg at `descendSpeed` to begin with, rising to this at the top.
    static let escapeSpeed: Float = 70
    /// Where its position can be with the whole sprite in view.
    static let viewMin = Vec2(48, 76)
    static let viewMax = Vec2(Game.width - 48, Game.height - 8)

    /// Where its path has got to. The sprite trails about 0.2 s behind, on a spring that smooths
    /// out sudden changes of speed (damped just enough not to bounce).
    private var pathPosition = Vec2.zero
    private var spring = Spring2D(stiffness: 200, damping: 40)
    /// Where the sprite is.
    var position: Vec2 { spring.position }
    var mode = Mode.inactive
    var health: Float = 0
    /// The path it is flying along, and how far along it is (0...1).
    var curve = CubicBezier()
    var t: Float = 0
    var speed: Float = 1
    var targetEgg: Int?
    /// The colour it flickers with while the laser is on it.
    var burn: Color?

    mutating func activate(_ random: Random) {
        mode = .swooping
        curve.p0 = [random.range(0, Game.width), -30]
        curve.p1 = [curve.p0.x, 30]
        pathPosition = curve.p0
        spring.teleport(to: pathPosition)
        burn = nil
        health = Grabber.baseHealth
        targetEgg = nil
        continueSwoop(random)
    }

    mutating func deactivate(_ eggs: inout EggControl) {
        mode = .inactive
        if let targetEgg {
            eggs.release(targetEgg)
        }
    }

    private func randomPoint(hLim: Float, vLim: Float, _ random: Random) -> Vec2 {
        [random.range(hLim, Game.width - hLim), Game.height * 0.4 + random.centered(200 - vLim)]
    }

    private mutating func continueSwoop(_ random: Random) {
        curve.p2 = randomPoint(hLim: 80, vLim: 50, random)
        curve.p3 = randomPoint(hLim: 50, vLim: 20, random)
        t = 0
    }

    private mutating func nextDestination(_ random: Random) {
        // Carry on in the direction the last curve ended in.
        let direction = curve.p3 - curve.p2
        // A curve stays within its control points, and the others are always in view.
        curve.p1 = (curve.p3 + direction * (random.centered() + 1))
            .elementwiseMax(Grabber.viewMin)
            .elementwiseMin(Grabber.viewMax)
        curve.p0 = curve.p3
        if mode == .tracking {
            mode = .locked
        } else {
            continueSwoop(random)
            if let targetEgg {
                curve.p3.x = EggControl.eggX(targetEgg)
                mode = .tracking
            }
        }
    }

    mutating func blast(_ delta: Float, _ eggs: inout EggControl, _ random: Random) {
        burn = random.biasedChoice(from: laserColors)
        // The laser stops it dead. If it survives, it speeds up again smoothly.
        spring.teleport(to: position)
        health -= delta
        if health <= 0 {
            deactivate(&eggs)
        }
    }

    mutating func move(_ delta: Float, _ eggs: inout EggControl, _ random: Random) {
        switch mode {
        case .inactive:
            break
        case .locked:
            pathPosition.y += Grabber.descendSpeed * delta
            spring.step(to: pathPosition, delta)
            if position.y > Game.height - 20 {
                mode = .grabbed
            }
        case .grabbed:
            guard let target = targetEgg else { preconditionFailure("grabbed without an egg") }
            let climbed = 1 - pathPosition.y / Game.height
            let climbSpeed = Grabber.descendSpeed + (Grabber.escapeSpeed - Grabber.descendSpeed) * climbed
            pathPosition.y -= climbSpeed * delta
            spring.step(to: pathPosition, delta)
            eggs.raise(target, to: position.y)
            if position.y < -5 {
                eggs.steal(target)
                targetEgg = nil
                deactivate(&eggs)
            }
        case .swooping, .tracking:
            t += Grabber.dt * delta * speed
            pathPosition = curve.point(at: min(t, 1))
            spring.step(to: pathPosition, delta)
            if t > 1 {
                nextDestination(random)
            }
        }
    }
}

struct GrabberControl {
    static let maxGrabbers = 4
    static let spawnTime: Float = 5
    static let lockTime: Float = 20

    private(set) var grabbers = Array(repeating: Grabber(), count: maxGrabbers)
    /// Seconds until the next one appears, and until the next one goes for an egg.
    private var spawnTime = GrabberControl.spawnTime
    private var lockTime = GrabberControl.lockTime
    private var hitIndex: Int?

    /// The lowest grabber above `rayX`, and where the ray meets it.
    func traceRay(_ rayX: Float) -> (index: Int, y: Float)? {
        var hit: (index: Int, y: Float)?
        for (i, grabber) in grabbers.enumerated() where grabber.mode != .inactive && abs(grabber.position.x - rayX) < 35 {
            let y = grabber.position.y - 30
            if y > hit?.y ?? 0 {
                hit = (i, y)
            }
        }
        return hit
    }

    mutating func setHit(_ index: Int?) {
        if let hitIndex, hitIndex != index {
            grabbers[hitIndex].burn = nil
        }
        hitIndex = index
    }

    mutating func update(_ delta: Float, _ eggs: inout EggControl, _ random: Random) {
        var inactiveIndex: Int?
        for i in grabbers.indices {
            if grabbers[i].mode == .inactive {
                inactiveIndex = i
            } else if i == hitIndex {
                grabbers[i].blast(delta, &eggs, random)
            } else {
                grabbers[i].move(delta, &eggs, random)
            }
        }

        spawnTime -= delta
        if spawnTime < 0 {
            spawnTime = random.spread(GrabberControl.spawnTime, 3)
            if let inactiveIndex {
                grabbers[inactiveIndex].activate(random)
            }
        }

        lockTime -= delta
        if lockTime < 0 {
            lockTime = random.spread(GrabberControl.lockTime, 12)
            for _ in 0..<6 {
                let i = random.integer(grabbers.count)
                if grabbers[i].mode == .swooping && grabbers[i].targetEgg == nil {
                    grabbers[i].targetEgg = eggs.select(random)
                    if grabbers[i].targetEgg != nil { break }
                }
            }
        }
    }
}

/// All the kinds of enemy: only grabbers so far.
struct EnemyControl {
    enum ID: Equatable {
        case grabber(Int)
    }

    struct Hit {
        var id: ID
        var y: Float
    }

    private(set) var grabbers = GrabberControl()

    func traceRay(_ rayX: Float) -> Hit? {
        grabbers.traceRay(rayX).map { Hit(id: .grabber($0.index), y: $0.y) }
    }

    mutating func setHit(_ id: ID?) {
        switch id {
        case .grabber(let index): grabbers.setHit(index)
        case nil: grabbers.setHit(nil)
        }
    }

    mutating func update(_ delta: Float, _ eggs: inout EggControl, _ random: Random) {
        grabbers.update(delta, &eggs, random)
    }
}
