import SwiftUI
import UIKit

// Haptic leggerissimo mentre la frase si scrive: non è un effetto, è il ritmo della lettura.
@MainActor
enum TypingHaptics {
    private static let generator = UIImpactFeedbackGenerator(style: .light)

    static func prepare() {
        generator.prepare()
    }

    static func tick() {
        generator.impactOccurred(intensity: 0.78)
    }
}

// Scrive il testo un carattere alla volta, con Reduce Motion rispettato.
struct TypewriterText: View {
    let text: String
    var font: Font = .system(.largeTitle, design: .default, weight: .semibold)
    var color: Color = KotobaTheme.primaryText

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visibleCount = 0
    @State private var task: Task<Void, Never>?

    var body: some View {
        Text(String(text.prefix(visibleCount)))
            .font(font)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
            .onAppear { start() }
            .onChange(of: text) { _, _ in start() }
            .onDisappear { task?.cancel() }
            .accessibilityLabel(text)
    }

    private func start() {
        task?.cancel()
        if reduceMotion {
            visibleCount = text.count
            return
        }
        visibleCount = 0
        let characters = Array(text)
        guard !characters.isEmpty else { return }
        TypingHaptics.prepare()
        task = Task { @MainActor in
            for index in 1...characters.count {
                if Task.isCancelled { return }
                try? await Task.sleep(for: .milliseconds(42))
                visibleCount = index
                if index == 1 || (index - 1) % 5 == 0 {
                    TypingHaptics.prepare()
                }
                TypingHaptics.tick()
            }
        }
    }
}
