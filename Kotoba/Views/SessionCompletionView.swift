import SwiftUI

// Un solo modo di finire una sessione: dire cosa è successo, quanto si è
// cresciuti e offrire il passo successivo. Nessun loop automatico.
struct SessionCompletionView: View {
    let summary: SessionSummary
    var onRepeat: (() -> Void)? = nil
    var onNextLevel: ((Int) -> Void)? = nil
    var onClose: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(summary.outcome == .levelUp ? KotobaTheme.correct : KotobaTheme.action)
                VStack(alignment: .leading, spacing: 4) {
                    Text(summary.title)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Text(summary.headline)
                        .font(.headline)
                        .foregroundStyle(KotobaTheme.primaryText)
                }
            }

            Text(summary.detail)
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if !summary.stats.isEmpty {
                HStack(spacing: 10) {
                    ForEach(summary.stats) { stat in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(stat.value)
                                .font(.title3.weight(.semibold).monospacedDigit())
                                .foregroundStyle(KotobaTheme.primaryText)
                            Text(stat.label)
                                .font(.caption2)
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }

            if let weakest = summary.weakest, !weakest.isEmpty {
                Label("Da rinforzare: \(weakest)", systemImage: "target")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(KotobaTheme.action)
            }

            if let target = summary.nextLevel {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: levelProgress)
                        .tint(KotobaTheme.action)
                    Text("Il livello \(target) si conquista con le prove, non con la fretta.")
                        .font(.caption2)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
            }

            VStack(spacing: 10) {
                Button {
                    primaryAction()
                } label: {
                    Label(primaryTitle, systemImage: primaryIcon)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(KotobaTheme.action)

                if showsRepeat {
                    Button("Ripeti") { onRepeat?() }
                        .buttonStyle(.glass)
                        .tint(KotobaTheme.action)
                        .frame(maxWidth: .infinity)
                }

                if let onClose {
                    Button("Chiudi") { onClose() }
                        .buttonStyle(.plain)
                        .foregroundStyle(KotobaTheme.secondaryText)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(KotobaTheme.border, lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
    }

    private var icon: String {
        switch summary.outcome {
        case .levelUp: "arrow.up.circle.fill"
        case .ready: "sparkles"
        case .maxLevel: "checkmark.seal.fill"
        case .steady: "checkmark.circle.fill"
        }
    }

    private var levelProgress: Double {
        guard let target = summary.nextLevel else { return 1 }
        let current = Double(summary.levelAfter)
        return min(1, max(0, (current - 1) / Double(max(1, target - 1))))
    }

    private var primaryTitle: String {
        switch summary.outcome {
        case .levelUp:
            return "Continua al livello \(summary.levelAfter)"
        case .ready:
            return "Sfida il livello \(summary.nextLevel ?? summary.levelAfter)"
        case .maxLevel:
            return "Ripeti"
        case .steady:
            return "Ripeti"
        }
    }

    private var primaryIcon: String {
        switch summary.outcome {
        case .levelUp, .ready: "arrow.right"
        case .maxLevel, .steady: "arrow.counterclockwise"
        }
    }

    private var showsRepeat: Bool {
        switch summary.outcome {
        case .levelUp, .ready: true
        case .steady, .maxLevel: false
        }
    }

    private func primaryAction() {
        switch summary.outcome {
        case .levelUp:
            onNextLevel?(summary.levelAfter)
        case .ready:
            onNextLevel?(summary.nextLevel ?? summary.levelAfter)
        case .steady, .maxLevel:
            onRepeat?()
        }
    }
}
