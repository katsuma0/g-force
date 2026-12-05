import CoreMotion
import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class MotionModel {
    static let sampleRate: Double = 100

    private(set) var current: Double = 1
    private(set) var history = RollingBuffer(capacity: 300)
    private(set) var isAvailable = true
    private(set) var round = Round()
    private(set) var lastRank: Int?
    private(set) var justSetRecord = false

    var sessionPeak: Double { sessionTracker.peak }

    let store: ScoreStore

    private var sessionTracker = PeakTracker()
    private let manager = CMMotionManager()
    private let recordHaptic = UINotificationFeedbackGenerator()
    @ObservationIgnored private var lastRecordBuzz = Date.distantPast

    init(store: ScoreStore = ScoreStore()) {
        self.store = store
    }

    func start() {
        guard manager.isDeviceMotionAvailable else {
            isAvailable = false
            return
        }
        guard !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1 / Self.sampleRate
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            let g = GForce.total(
                gravity: Vector3(x: motion.gravity.x, y: motion.gravity.y, z: motion.gravity.z),
                userAcceleration: Vector3(
                    x: motion.userAcceleration.x,
                    y: motion.userAcceleration.y,
                    z: motion.userAcceleration.z
                )
            )
            // Updates are delivered on the main queue, so this is safe.
            MainActor.assumeIsolated {
                self?.ingest(g, at: Date())
            }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
    }

    func ingest(_ g: Double, at now: Date) {
        current = g
        history.append(g)
        sessionTracker.record(g)

        // Ignore "records" that are just gravity, so a fresh install doesn't buzz on launch.
        if store.updateRecord(g), g >= 1.5 {
            justSetRecord = true
            // Don't machine-gun the haptic while you're still mid-swing.
            if now.timeIntervalSince(lastRecordBuzz) > 0.6 {
                recordHaptic.notificationOccurred(.success)
                lastRecordBuzz = now
            }
        }

        if round.isActive, let peak = round.tick(g: g, at: now) {
            lastRank = store.submit(peak, date: now)
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }

    func resetSession() {
        sessionTracker.reset()
        justSetRecord = false
    }

    func startRound() {
        lastRank = nil
        round.start(at: Date())
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func cancelRound() {
        round.cancel()
    }
}
