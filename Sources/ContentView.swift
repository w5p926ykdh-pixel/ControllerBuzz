import SwiftUI

struct ContentView: View {
    @StateObject private var buzzer = Buzzer()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 24) {
            Text(buzzer.controllerName.map { "🎮 \($0)" } ?? "No controller connected")
                .font(.headline)
                .foregroundColor(.secondary)

            Button(action: { buzzer.toggle() }) {
                Text(buzzer.isBuzzing ? "STOP" : "START")
                    .font(.system(size: 44, weight: .heavy))
                    .foregroundColor(.white)
                    .frame(width: 240, height: 240)
                    .background(Circle().fill(buzzer.isBuzzing ? Color.red : Color.green))
            }

            Text(buzzer.isBuzzing ? "Buzzing forever…" : "Tap, or press A on your controller")
                .foregroundColor(.secondary)

            if let message = buzzer.message {
                Text(message)
                    .font(.footnote)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .padding()
        .onChange(of: scenePhase) { phase in
            if phase != .active { buzzer.stop() }
        }
    }
}
