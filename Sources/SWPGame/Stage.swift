import Jynx

/// The game on screen: a layer of sprites, over lines and text drawn directly. Both use the
/// game's coordinates, scaled to fit the window.
@MainActor
final class Stage {
    enum SpriteID: Hashable {
        case bottom(Int)
        case egg(Int)
        case gun
        case grabber(Int)
    }

    private let context: AppContext
    private let canvas: Canvas
    private let sprites: SpriteLayer<SpriteID, Void>
    private(set) var isLoaded = false

    init(_ context: AppContext) {
        self.context = context
        canvas = Canvas(gpu: context.gpu)
        sprites = SpriteLayer(context: context)
        context.addLayer(sprites)

        let assets = Assets(context)
        Task {
            do {
                try await load(assets)
            } catch {
                print("SWPGame: \(error)")
            }
        }
    }

    /// Adds the sprites, back to front. `show` puts those that move in their places.
    private func load(_ assets: Assets) async throws {
        let bottom = try await assets.image("bottom.png")
        let egg = try await assets.image("egg.png")
        let gun = try await assets.image("gun2.png")
        let grabber = try await assets.image("grabber3.png")

        for i in 0..<8 {
            sprites.add(.bottom(i), sprite: Sprite(texture: bottom, pivotX: 0, pivotY: 1),
                        info: SpriteInfo(x: Double(i) * 160, y: Double(Game.height)))
        }
        for i in 0..<EggControl.count {
            sprites.add(.egg(i), sprite: Sprite(texture: egg, pivotX: 0.5, pivotY: 0.5), info: SpriteInfo(x: 0, y: 0))
        }
        sprites.add(.gun, sprite: Sprite(texture: gun, pivotX: 0.5, pivotY: 0.5), info: SpriteInfo(x: 0, y: 0))
        for i in 0..<GrabberControl.maxGrabbers {
            sprites.add(.grabber(i), sprite: Sprite(texture: grabber, pivotX: 0.5, pivotY: 0.9), info: SpriteInfo(x: 0, y: 0))
        }
        isLoaded = true
    }

    /// Makes the whole field as big as fits in the middle of the window.
    func fit() {
        let width = Double(Game.width), height = Double(Game.height)
        let unitsPerPixel = max(width / Double(max(context.width, 1)), height / Double(max(context.height, 1)))
        sprites.placement = LayerPlacement(
            size: .fixed(width: width / unitsPerPixel, height: height / unitsPerPixel),
            pin: .middleCenter, scale: unitsPerPixel)
    }

    /// Moves the sprites to where the game has them.
    func show(_ game: Game) {
        for (i, egg) in game.eggs.eggs.enumerated() {
            sprites.update(.egg(i)) {
                $0.info.x = Double(egg.x)
                $0.info.y = Double(egg.y)
                $0.isHidden = egg.mode == .stolen
            }
        }
        sprites.update(.gun) {
            $0.info.x = Double(game.gun.position.x)
            $0.info.y = Double(game.gun.position.y)
        }
        for (i, grabber) in game.enemies.grabbers.grabbers.enumerated() {
            sprites.update(.grabber(i)) {
                $0.info.x = Double(grabber.position.x)
                $0.info.y = Double(grabber.position.y)
                $0.isHidden = grabber.mode == .inactive
                // Half its own colour and half the burn's.
                $0.info.tint = (grabber.burn ?? .black).mixed(with: .black, 0.5)
                $0.info.fade = grabber.burn == nil ? 0 : 0.5
            }
        }
    }

    /// Draws what isn't a sprite, under the sprites.
    func draw(_ game: Game, _ frame: GPUFrame) {
        canvas.withState {
            if let geometry = context.geometry(of: sprites) { canvas.apply(geometry.transform) }
            canvas.clip(x: 0, y: 0, width: Double(Game.width), height: Double(Game.height))

            for grabber in game.enemies.grabbers.grabbers {
                canvas.stroke(Path(grabber.curve), color: Color(hex: 0x663366), lineWidth: 2)
            }
            if let ray = game.gun.ray {
                let x = Double(game.gun.position.x)
                canvas.drawLine(x0: x, y0: Double(game.gun.position.y + 5), x1: x, y1: Double(ray.endY),
                                color: ray.color, lineWidth: Double(ray.thickness))
            }
            if game.isOver {
                canvas.fillText("Game Over", x: Double(Game.width / 2), y: Double(Game.height / 2),
                                size: 48, color: .white, align: .center, baseline: .middle)
            }
        }
        frame.renderPass(clear: Color(hex: 0x0F1299)) { canvas.render(in: $0) }
    }
}

extension Path {
    init(_ curve: CubicBezier) {
        self.init {
            $0.move(to: Double(curve.p0.x), Double(curve.p0.y))
            $0.cubic(to: Double(curve.p3.x), Double(curve.p3.y),
                     control1: Double(curve.p1.x), Double(curve.p1.y),
                     control2: Double(curve.p2.x), Double(curve.p2.y))
        }
    }
}

extension Sprite {
    /// A whole texture, with its pivot at a fraction of its width and height.
    init(texture: GPUTexture, pivotX: Double, pivotY: Double) {
        self.init(texture: texture, originX: pivotX * Double(texture.width), originY: pivotY * Double(texture.height))
    }
}
