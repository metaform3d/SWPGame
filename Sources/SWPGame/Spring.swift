import Jynx

/// A mass on a damped spring that trails after a moving target.
struct Spring2D {
    private(set) var position: Vec2
    private(set) var velocity = Vec2.zero
    /// Higher is stiffer and faster.
    var stiffness: Float
    /// Friction: higher settles faster, with less bounce.
    var damping: Float
    var mass: Float

    init(position: Vec2 = .zero, stiffness: Float = 150, damping: Float = 15, mass: Float = 1) {
        self.position = position
        self.stiffness = stiffness
        self.damping = damping
        self.mass = mass
    }

    /// The longest step to take at once: a stiff spring flies apart if they are too long.
    private static let maxStep: Float = 1 / 60

    /// Advances by `dt` seconds, and returns the mass's new position.
    @discardableResult
    mutating func step(to target: Vec2, _ dt: Float) -> Vec2 {
        guard dt > 0 else { return position }
        let count = max(1, (dt / Spring2D.maxStep).rounded(.up))
        let step = dt / count
        for _ in 0..<Int(count) {
            let force = (target - position) * stiffness - velocity * damping
            // Semi-implicit Euler: the new velocity moves the position.
            velocity += force / mass * step
            position += velocity * step
        }
        return position
    }

    /// Jumps to a position and stops there.
    mutating func teleport(to position: Vec2) {
        self.position = position
        velocity = .zero
    }
}
