import SwiftUI

// Il profilo di abilità non è un punteggio: è una mappa di cosa sai fare.
// Si apre da Esplora e si aggiorna da solo con ripasso, quiz, frasi e conversazioni.
struct AbilityProfileView: View {
    @ObservedObject private var engine = AbilityEngine.shared
    @Environment(\.dismiss) private var dismiss

    private var profile: AbilityProfile { engine.profile }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                if let next = profile.nextLevelAt {
                    nextLevel(next)
                }
                weekly
                metrics
                explanation
            }
            .padding(24)
        }
        .background(KotobaTheme.background.ignoresSafeArea())
        .navigationTitle("Il tuo livello")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Livello \(profile.level)", systemImage: "chart.bar.fill")
                .font(.system(.headline, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.action)
            Text(profile.levelTitle)
                .font(.system(.largeTitle, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            HStack(spacing: 12) {
                Text("\(Int(profile.overall * 100))%")
                    .font(.system(.title2, design: .default, weight: .semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
                Text("capacità complessiva")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            if let weakest = profile.weakest {
                Text("Il punto da rinforzare: \(weakest.name)")
                    .font(.subheadline)
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
        }
        .padding(20)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(KotobaTheme.border, lineWidth: 1))
    }

    private func nextLevel(_ target: Double) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Prossimo passo")
                .font(.system(.headline, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            ProgressView(value: min(1, max(0, profile.overall / max(0.01, target))))
                .tint(KotobaTheme.action)
            Text("Quando arrivi a \(Int(target * 100))% e a 8 espressioni diverse, il livello sale. Mai scendere: si sale solo.")
                .font(.caption)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(18)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(KotobaTheme.border, lineWidth: 1))
    }

    private var weekly: some View {
        let weekAgo = Date().addingTimeInterval(-7 * 24 * 60 * 60)
        let events = profile.events.filter { $0.date > weekAgo }
        return VStack(alignment: .leading, spacing: 8) {
            Text("Questa settimana")
                .font(.system(.headline, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(events.count)")
                        .font(.system(.title2, design: .default, weight: .semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Text("momenti di pratica")
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(profile.realConversations)")
                        .font(.system(.title2, design: .default, weight: .semibold))
                        .foregroundStyle(KotobaTheme.primaryText)
                    Text("conversazioni vere")
                        .font(.caption)
                        .foregroundStyle(KotobaTheme.secondaryText)
                }
            }
            Text("Non conta la perfezione: conta esserci stato.")
                .font(.caption)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KotobaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(KotobaTheme.border, lineWidth: 1))
    }

    private var metrics: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Come sei messo")
                .font(.system(.headline, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            ForEach(AbilityMetric.all(profile)) { metric in
                AbilityMetricRow(metric: metric)
            }
        }
    }

    private var explanation: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Perché questo profilo")
                .font(.system(.headline, design: .default, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Ogni risposta aggiorna il profilo in base a cosa hai capito, a quanto hai parlato, alla difficoltà della situazione e a quanto è servito il tuo aiuto. La conversazione conta più delle singole parole; le espressioni difficili contano più di quelle facili. Le carte facili non gonfiano il livello.")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text("Il livello propone scene e storie un po' più difficili, ma non ti chiude fuori: puoi sempre scegliere una scena più semplice.")
                .font(.subheadline)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct AbilityMetric: Identifiable {
    let id: String
    let label: String
    let value: Double
    let hint: String

    static func all(_ profile: AbilityProfile) -> [AbilityMetric] {
        [
            AbilityMetric(id: "recognition", label: "Riconoscimento", value: profile.recognition, hint: "capire ascoltando"),
            AbilityMetric(id: "production", label: "Produzione", value: profile.production, hint: "dirlo senza aiuto"),
            AbilityMetric(id: "conversation", label: "Conversazione", value: profile.conversation, hint: "portare avanti lo scambio"),
            AbilityMetric(id: "fluency", label: "Fluenza", value: profile.fluency, hint: "senza blocchi"),
            AbilityMetric(id: "listening", label: "Ascolto", value: profile.listening, hint: "voce naturale"),
            AbilityMetric(id: "grammar", label: "Struttura", value: profile.grammar, hint: "i pezzi che tornano"),
            AbilityMetric(id: "vocabulary", label: "Vocabolario", value: profile.vocabulary, hint: "quante espressioni"),
            AbilityMetric(id: "contexts", label: "Contesti", value: profile.contexts, hint: "situazioni diverse"),
            AbilityMetric(id: "register", label: "Registro", value: profile.register, hint: "amici o sconosciuti"),
            AbilityMetric(id: "repair", label: "Riparazione", value: profile.repair, hint: "quando non capisci"),
            AbilityMetric(id: "retention", label: "Memoria", value: profile.retention, hint: "dopo qualche giorno"),
            AbilityMetric(id: "independence", label: "Autonomia", value: profile.independence, hint: "senza suggerimenti")
        ]
    }
}

private struct AbilityMetricRow: View {
    let metric: AbilityMetric

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(metric.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
                Spacer()
                Text("\(Int(metric.value * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(KotobaTheme.secondaryText)
            }
            ProgressView(value: min(1, max(0, metric.value)))
                .tint(KotobaTheme.action)
            Text(metric.hint)
                .font(.caption2)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
    }
}
