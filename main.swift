import Foundation
import GameController
import CoreHaptics

/// Press A on a controller to start vibrating forever. Press A again to stop.
final class Buzzer {
    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?
    private(set) var isBuzzing = false

    func toggle(on controller: GCController) {
        isBuzzing ? stop() : start(on: controller)
    }

    private func start(on controller: GCController) {
        guard let haptics = controller.haptics,
              let engine = haptics.createEngine(withLocality: .default) else {
            print("⚠️ This controller doesn't support haptics.")
            return
        }
        do {
            engine.resetHandler = { [weak self] in
                // Restart the engine if the system resets it while buzzing.
                guard let self = self, self.isBuzzing else { return }
                try? engine.start()
                try? self.player?.start(atTime: CHHapticTimeImmediate)
            }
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

            self.engine = engine
            self.player = player
            isBuzzing = true
            print("📳 Buzzing... press A again to stop.")
        } catch {
            print("⚠️ Haptics error: \(error)")
        }
    }

    private func stop() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        engine?.stop(completionHandler: nil)
        player = nil
        engine = nil
        isBuzzing = false
        print("✋ Stopped.")
    }
}

let buzzer = Buzzer()

func setUp(_ controller: GCController) {
    print("🎮 Connected: \(controller.vendorName ?? "Unknown controller")")
    guard let pad = controller.extendedGamepad else { return }
    pad.buttonA.pressedChangedHandler = { _, _, pressed in
        if pressed { buzzer.toggle(on: controller) }
    }
}

GCController.shouldMonitorBackgroundEvents = true

NotificationCenter.default.addObserver(
    forName: .GCControllerDidConnect, object: nil, queue: .main
) { note in
    if let c = note.object as? GCController { setUp(c) }
}

NotificationCenter.default.addObserver(
    forName: .GCControllerDidDisconnect, object: nil, queue: .main
) { _ in
    print("🔌 Controller disconnected.")
}

GCController.controllers().forEach(setUp)
GCController.startWirelessControllerDiscovery {}

print("Waiting for a controller... (Ctrl+C to quit)")
RunLoop.main.run()
