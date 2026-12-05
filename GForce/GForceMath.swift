import Foundation

struct Vector3: Equatable {
    var x: Double
    var y: Double
    var z: Double

    static let zero = Vector3(x: 0, y: 0, z: 0)

    var magnitude: Double { (x * x + y * y + z * z).squareRoot() }

    static func + (lhs: Vector3, rhs: Vector3) -> Vector3 {
        Vector3(x: lhs.x + rhs.x, y: lhs.y + rhs.y, z: lhs.z + rhs.z)
    }
}

enum GForce {
    /// Total g the phone feels. Gravity counts, so a phone sitting still reads 1.0 G,
    /// same as a real g-meter. Core Motion already reports both vectors in g units.
    static func total(gravity: Vector3, userAcceleration: Vector3) -> Double {
        (gravity + userAcceleration).magnitude
    }
}

enum GRating: Int, CaseIterable {
    case couch, rollerCoaster, f1, fighterPilot, blackout

    init(g: Double) {
        switch g {
        case ..<1.5: self = .couch
        case ..<3: self = .rollerCoaster
        case ..<5: self = .f1
        case ..<8: self = .fighterPilot
        default: self = .blackout
        }
    }

    var title: String {
        switch self {
        case .couch: return "Couch Mode"
        case .rollerCoaster: return "Roller Coaster"
        case .f1: return "F1 Corner"
        case .fighterPilot: return "Fighter Pilot"
        case .blackout: return "Blackout"
        }
    }

    var blurb: String {
        switch self {
        case .couch: return "That's basically just gravity. You can swing way harder."
        case .rollerCoaster: return "A decent coaster drop. Now put your arm into it."
        case .f1: return "F1 drivers pull this in every fast corner. You're getting there."
        case .fighterPilot: return "Pilots wear g-suits for this. Your phone didn't get one."
        case .blackout: return "Most people pass out around here. Don't let go of your phone."
        }
    }
}

struct PeakTracker {
    private(set) var peak: Double = 0

    /// Returns true when this reading beats the current peak.
    @discardableResult
    mutating func record(_ g: Double) -> Bool {
        guard g > peak else { return false }
        peak = g
        return true
    }

    mutating func reset() { peak = 0 }
}

struct RollingBuffer {
    let capacity: Int
    private(set) var values: [Double] = []

    init(capacity: Int) {
        self.capacity = max(1, capacity)
    }

    mutating func append(_ value: Double) {
        values.append(value)
        if values.count > capacity {
            values.removeFirst(values.count - capacity)
        }
    }
}

/// A timed challenge: short countdown, then a few seconds to hit your hardest swing.
struct Round: Equatable {
    enum Phase: Equatable {
        case idle
        case countdown(until: Date)
        case live(until: Date)
        case done(peak: Double)
    }

    static let countdownLength: TimeInterval = 3
    static let liveLength: TimeInterval = 5

    private(set) var phase: Phase = .idle
    private(set) var peak: Double = 0

    var isActive: Bool {
        switch phase {
        case .countdown, .live: return true
        case .idle, .done: return false
        }
    }

    mutating func start(at now: Date) {
        peak = 0
        phase = .countdown(until: now.addingTimeInterval(Self.countdownLength))
    }

    mutating func cancel() {
        peak = 0
        phase = .idle
    }

    /// Feed every sample in. Returns the round's peak once, at the moment the round ends.
    mutating func tick(g: Double, at now: Date) -> Double? {
        switch phase {
        case .idle, .done:
            return nil
        case .countdown(let until):
            guard now >= until else { return nil }
            peak = 0
            phase = .live(until: until.addingTimeInterval(Self.liveLength))
            return tick(g: g, at: now)
        case .live(let until):
            if now < until {
                peak = max(peak, g)
                return nil
            }
            phase = .done(peak: peak)
            return peak
        }
    }
}
