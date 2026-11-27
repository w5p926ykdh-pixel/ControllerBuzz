import Foundation
import GameController
import CoreHaptics

/// Vibrates a connected game controller forever until toggled off.
final class Buzzer: ObservableObject {
    @Published private(set) var isBuzzing = false
    @Published private(set) var controllerName: String?
    @Published var message: String?

    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?

    init() {
        NotificationCenter.default.addObserver(
            forName: .GCControllerDidConnect, object: nil, queue: .main
        ) { [weak self] note in
            if let c = note.object as? GCController { self?.attach(c) }
        }
        NotificationCenter.default.addObserver(
            forName: .GCControllerDidDisconnect, object: nil, queue: .main
        ) { [weak self] _ in
            self?.stop()
            self?.controllerName = GCController.controllers().first?.vendorName
        }
        GCController.controllers().forEach(attach)
        GCController.startWirelessControllerDiscovery {}
    }

    private func attach(_ controller: GCController) {
        controllerName = controller.vendorName ?? "Controller"
        controller.extendedGamepad?.buttonA.pressedChangedHandler = { [weak self] _, _, pressed in
            if pressed { DispatchQueue.main.async { self?.toggle() } }
        }
    }

    func toggle() {
        isBuzzing ? stop() : start()
    }

    private func start() {
        message = nil
        guard let controller = GCController.controllers().first else {
            message = "No controller connected. Pair one in Settings > Bluetooth."
            return
        }
        guard let haptics = controller.haptics else {
            message = "This controller doesn't support haptics."
            return
        }

        // Try each motor area the controller supports until one works.
        let order: [GCHapticsLocality] = [.default, .all, .handles, .leftHandle, .rightHandle]
        let candidates = order.filter { haptics.supportedLocalities.contains($0) }
        var lastError: Error?

        for locality in candidates {
            guard let engine = haptics.createEngine(withLocality: locality) else { continue }
            engine.isAutoShutdownEnabled = false
            engine.playsHapticsOnly = true
            do {
                let player = try makePlayer(for: engine)
                engine.resetHandler = { [weak self] in
                    guard let self = self, self.isBuzzing else { return }
                    try? engine.start()
                    try? self.player?.start(atTime: CHHapticTimeImmediate)
                }
                self.engine = engine
                self.player = player
                isBuzzing = true
                return
            } catch {
                lastError = error
                engine.stop(completionHandler: nil)
            }
        }

        let names = haptics.supportedLocalities.map { $0.rawValue }.sorted().joined(separator: ", ")
        message = "Haptics failed: \(lastError?.localizedDescription ?? "no usable motor"). "
            + "Supported: \(names.isEmpty ? "none" : names)"
    }

    private func makePlayer(for engine: CHHapticEngine) throws -> CHHapticAdvancedPatternPlayer {
        try engine.start()
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
            ],
            relativeTime: 0,
            duration: 30 // max per event; looping makes it endless
        )
        let pattern = try CHHapticPattern(events: [event], parameters: [])
        let player = try engine.makeAdvancedPlayer(with: pattern)
        player.loopEnabled = true
        try player.start(atTime: CHHapticTimeImmediate)
        return player
    }

    func stop() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        engine?.stop(completionHandler: nil)
        player = nil
        engine = nil
        isBuzzing = false
    }
}
