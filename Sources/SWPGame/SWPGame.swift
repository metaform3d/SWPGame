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
    var heldKeys: Set<Key> = []

    init(context: AppContext) {
        stage = Stage(context)
    }

    mutating func handle(_ event: InputEvent) -> Bool {
        switch event {
        case .keyDown(let key) where [.arrowLeft, .arrowRight, .space].contains(key):
            heldKeys.insert(key)
            return true
        case .keyUp(let key):
            return heldKeys.remove(key) != nil
        case .focusLost:
            heldKeys = []
            return false
        default:
            return false
        }
    }

    mutating func update(_ time: FrameTime) {
        stage.fit()
        guard stage.isLoaded else { return }
        // The cap keeps things from jumping after a pause, such as a hidden browser tab.
        game.update(Float(min(time.delta, 0.2)), Controls(
            left: heldKeys.contains(.arrowLeft),
            right: heldKeys.contains(.arrowRight),
            fire: heldKeys.contains(.space)
        ))
        stage.show(game)
    }

    func draw(_ frame: GPUFrame) {
        stage.draw(game, frame)
    }
}
