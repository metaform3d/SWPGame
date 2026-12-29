import Jynx

/// What the player is holding down.
struct Controls: OptionSet {
    let rawValue: Int

    static let left = Controls(rawValue: 1 << 0)
    static let right = Controls(rawValue: 1 << 1)
    static let fire = Controls(rawValue: 1 << 2)
}

struct Gun {
    static let speed: Float = 500
    static let limit: Float = 50

    /// The laser, as it flickers this frame.
    struct Ray {
        var color: Color
        var thickness: Float
        /// It goes from the gun up to here.
        var endY: Float
    }

    var position = Vec2(200, Game.height - 40)
    private(set) var ray: Ray?
    private var hit: EnemyControl.Hit?

    mutating func move(_ distance: Float) {
        position.x = min(max(position.x + distance, Gun.limit), Game.width - Gun.limit)
    }

    mutating func fire(at enemies: inout EnemyControl, _ random: Random) {
        let newHit = enemies.traceRay(position.x)
        if newHit?.id != hit?.id {
            hit = newHit
            enemies.setHit(newHit?.id)
        }
        ray = Ray(color: random.biasedChoice(from: laserColors),
                  thickness: random.boolean(fractionTrue: 0.2) ? 3 : 1,
                  endY: hit?.y ?? 0)
    }

    mutating func ceaseFire(_ enemies: inout EnemyControl) {
        hit = nil
        enemies.setHit(nil)
        ray = nil
    }
}

/// The state of the game and its rules, without any drawing. Distances are in the original's
/// pixels, on a `width` x `height` field with y down.
final class Game {
    static let width: Float = 1280
    static let height: Float = 720

    private(set) var eggs = EggControl()
    private(set) var gun = Gun()
    private(set) var enemies = EnemyControl()
    private let random: Random

    init(random: Random = Random()) {
        self.random = random
    }

    var isOver: Bool { eggs.aliveCount == 0 }

    func update(_ delta: Float, _ controls: Controls) {
        if isOver { return }

        if controls.contains(.fire) {
            gun.fire(at: &enemies, random)
        } else {
            gun.ceaseFire(&enemies)
            if controls.contains(.left) {
                gun.move(-Gun.speed * delta)
            } else if controls.contains(.right) {
                gun.move(Gun.speed * delta)
            }
        }
        eggs.update(delta)
        enemies.update(delta, &eggs, random)
    }
}
