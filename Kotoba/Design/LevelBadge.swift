import SwiftUI

// Il livello unico dell'app: leggilo qui, non in ogni schermata.
struct LevelBadge: View {
    @ObservedObject private var engine = AbilityEngine.shared
    @State private var highest = ProgressionStore.highestLevel()
    var compact = false

    private var level: Int {
        ProgressionRules.visibleLevel(profileLevel: engine.profile.level, highest: highest)
    }

    private var progress: Double {
        guard let target = engine.profile.nextLevelAt else { return 1 }
        return min(1, max(0, engine.profile.overall / max(0.01, target)))
    }

    var body: some View {
        NavigationLink {
            AbilityProfileView()
        } label: {
            VStack(alignment: .leading, spacing: compact ? 4 : 8) {
                HStack(spacing: 8) {
                    Image(systemName: "chart.bar.fill")
                        .font(compact ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
                        .foregroundStyle(KotobaTheme.action)
                    Text("Livello \(level) · \(engine.profile.levelTitle)")
                        .font(compact ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
                if !compact {
                    ProgressView(value: progress)
                        .tint(KotobaTheme.action)
                    Text(nextLabel)
                        .font(.caption2)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
            }
            .padding(compact ? 10 : 14)
            .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: compact ? 14 : 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: compact ? 14 : 18, style: .continuous)
                    .stroke(KotobaTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onAppear(perform: refresh)
        .onChange(of: engine.profile.level) { _, _ in refresh() }
        .accessibilityLabel("Livello \(level), \(engine.profile.levelTitle). Apri il tuo livello.")
    }

    private var nextLabel: String {
        if let target = engine.profile.nextLevelAt {
            return "Prossimo livello a \(Int(target * 100))%. Il livello non scende."
        }
        return "Livello massimo. Continua a usare quello che sai."
    }

    private func refresh() {
        if engine.profile.level > highest {
            highest = engine.profile.level
            ProgressionStore.record(engine.profile.level)
        }
    }
}
