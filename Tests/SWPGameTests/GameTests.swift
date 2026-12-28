import Jynx
import Testing
@testable import SWPGame

@Suite struct GameTests {
    let dt: Float = 1 / 60

    @Test func undefendedEggsAreAllStolen() {
        for seed in 0..<20 {
            let game = Game(random: Random(seed: UInt64(seed)))
            var seconds: Float = 0
            while !game.isOver && seconds < 3600 {
                game.update(dt, Controls())
                seconds += dt
            }
            #expect(game.isOver)
        }
    }

    @Test func gunStopsAtTheEdges() {
        let game = Game(random: Random(seed: 1))
        for _ in 0..<300 { game.update(dt, Controls(left: true)) }
        #expect(game.gun.position.x == 50)
        for _ in 0..<300 { game.update(dt, Controls(right: true)) }
        #expect(game.gun.position.x == 1230)
    }

    /// Waits for a grabber to lift an egg, then shoots it down.
    @Test func shotGrabberDropsItsEgg() throws {
        let game = Game(random: Random(seed: 1))
        var frames = 0
        // High enough that the ray ends well above the gun.
        while !game.eggs.eggs.contains(where: { $0.mode == .grab && $0.y < 500 }) {
            game.update(dt, Controls())
            frames += 1
            try #require(frames < 100_000)
        }
        let egg = try #require(game.eggs.eggs.firstIndex { $0.mode == .grab && $0.y < 500 })
        let grabber = try #require(game.enemies.grabbers.grabbers.firstIndex { $0.targetEgg == egg })
        let x = game.eggs.eggs[egg].x
        while abs(game.gun.position.x - x) > 10 {
            game.update(dt, game.gun.position.x > x ? Controls(left: true) : Controls(right: true))
        }

        game.update(dt, Controls(fire: true))
        #expect(game.gun.ray != nil)
        #expect(game.enemies.grabbers.grabbers[grabber].burn != nil)
        // Letting go clears the burn.
        game.update(dt, Controls())
        #expect(game.gun.ray == nil)
        #expect(game.enemies.grabbers.grabbers[grabber].burn == nil)

        frames = 0
        while game.eggs.eggs[egg].mode == .grab {
            game.update(dt, Controls(fire: true))
            frames += 1
            try #require(frames < 2000)
        }
        #expect(game.eggs.eggs[egg].mode == .fall)
        while game.eggs.eggs[egg].mode == .fall { game.update(dt, Controls(fire: true)) }
        #expect(game.eggs.eggs[egg].mode == .rest)
        #expect(game.eggs.eggs[egg].y == Egg.baseY)
    }

    /// At a normal frame rate, and at the longest frames the app allows.
    @Test(arguments: [1 / 60, 0.2] as [Float])
    func swoopingGrabbersStayInView(dt: Float) {
        for seed in 0..<20 {
            let game = Game(random: Random(seed: UInt64(seed)))
            var entered = Set<Int>()
            var seconds: Float = 0
            while !game.isOver && seconds < 600 {
                game.update(dt, Controls())
                seconds += dt
                for (i, grabber) in game.enemies.grabbers.grabbers.enumerated() {
                    guard grabber.mode == .swooping || grabber.mode == .tracking else {
                        entered.remove(i)
                        continue
                    }
                    let p = grabber.position, low = Grabber.viewMin, high = Grabber.viewMax
                    // They come in from above, at any x.
                    let inView = p.x >= low.x - 1 && p.x <= high.x + 1 && p.y >= low.y - 1 && p.y <= high.y + 1
                    if inView { entered.insert(i) }
                    if entered.contains(i) && !inView {
                        Issue.record("seed \(seed): grabber \(i) left the view at \(p)")
                        return
                    }
                }
            }
        }
    }

    @Test func grabberSpeedsUpAsItEscapes() throws {
        let game = Game(random: Random(seed: 1))
        /// Runs until an egg has been lifted to `y`, and returns how fast it is going up.
        func climbSpeed(at y: Float) throws -> Float {
            for _ in 0..<100_000 {
                let before = game.eggs.eggs
                game.update(dt, Controls())
                if let i = before.indices.first(where: { before[$0].mode == .grab && before[$0].y < y }) {
                    return (before[i].y - game.eggs.eggs[i].y) / dt
                }
            }
            throw CancellationError()
        }
        let low = try climbSpeed(at: 600), middle = try climbSpeed(at: 350), high = try climbSpeed(at: 50)
        #expect(low > Grabber.descendSpeed)
        #expect(middle > low + 5)
        #expect(high > middle + 5)
        #expect(high < Grabber.escapeSpeed)
    }

    @Test func springSettlesOnItsTarget() {
        var spring = Spring2D()
        for _ in 0..<600 { spring.step(to: [100, -40], dt) }
        #expect((spring.position - Vec2(100, -40)).length < 0.01)
    }
}
