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

    @Test func springSettlesOnItsTarget() {
        var spring = Spring2D()
        for _ in 0..<600 { spring.step(to: [100, -40], dt) }
        #expect((spring.position - Vec2(100, -40)).length < 0.01)
    }
}
