import UIKit

/// Un solo punto per l'aptico dell'app.
/// I generatori sono statici e preparati: creare un generatore a ogni tocco
/// perde i primi tick e rende la vibrazione irregolare.
@MainActor
enum KotobaHaptics {
    enum Kind: String, CaseIterable {
        case selection
        case light
        case soft
        case medium
        case rigid
        case success
        case warning
    }

    private static let selectionGenerator = UISelectionFeedbackGenerator()
    private static let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private static let softGenerator = UIImpactFeedbackGenerator(style: .soft)
    private static let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private static let rigidGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private static let notificationGenerator = UINotificationFeedbackGenerator()

    /// Da chiamare quando l'app torna attiva o prima di una raffica di tick.
    static func prepare() {
        selectionGenerator.prepare()
        lightGenerator.prepare()
        softGenerator.prepare()
        mediumGenerator.prepare()
        rigidGenerator.prepare()
        notificationGenerator.prepare()
    }

    static func play(_ kind: Kind) {
        switch kind {
        case .selection:
            selectionGenerator.selectionChanged()
            selectionGenerator.prepare()
        case .light:
            lightGenerator.impactOccurred(intensity: 0.55)
            lightGenerator.prepare()
        case .soft:
            softGenerator.impactOccurred(intensity: 0.42)
            softGenerator.prepare()
        case .medium:
            mediumGenerator.impactOccurred(intensity: 0.65)
            mediumGenerator.prepare()
        case .rigid:
            rigidGenerator.impactOccurred(intensity: 0.85)
            rigidGenerator.prepare()
        case .success:
            notificationGenerator.notificationOccurred(.success)
            notificationGenerator.prepare()
        case .warning:
            notificationGenerator.notificationOccurred(.warning)
            notificationGenerator.prepare()
        }
    }
}
