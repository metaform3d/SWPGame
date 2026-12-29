import Jynx

/// Guard the eggs from the grabbers: arrow keys move the gun, space fires the laser.
@main
struct SWPGame: App {
    static let config = AppConfig(
        title: "SWPGame",
        width: Int(Game.width),
        height: Int(Game.height),
        frames: .continuous
    )

    let game = Game()
    let stage: Stage
    let controls: KeyOptions<Controls>

    init(context: AppContext) {
        stage = Stage(context)
        controls = context.keyOptions([
            .arrowLeft: Controls.left, 
            .arrowRight: .right, 
            .space: .fire
        ])
    }

    mutating func update(_ time: FrameTime) {
        stage.fit()
        guard stage.isLoaded else { return }
        // The cap keeps things from jumping after a pause, such as a hidden browser tab.
        game.update(Float(min(time.delta, 0.2)), controls.current)
        stage.show(game)
    }

    func draw(_ frame: GPUFrame) {
        stage.draw(game, frame)
    }
}
