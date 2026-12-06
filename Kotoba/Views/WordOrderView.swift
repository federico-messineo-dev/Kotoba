import SwiftUI
import SwiftData

struct WordOrderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Card.createdAt) private var cards: [Card]
    @StateObject private var store = OrderStore()
    @StateObject private var speech = SpeechService()
    @State private var drill: OrderDrill?
    @State private var selected: [OrderPiece] = []
    @State private var feedback: OrderFeedback?
    @AppStorage("kotoba.order.introSeen") private var introSeen = false
    @State private var served = 0
    @State private var correct = 0
    @State private var levelBefore = 1
    @State private var startedAt = Date.now
    @State private var summary: SessionSummary?
    @State private var planLimit = 4

    private let fixedCard: Card?
    private let showsCloseButton: Bool

    init(card: Card? = nil, showsCloseButton: Bool = false) {
        self.fixedCard = card
        self.showsCloseButton = showsCloseButton
    }

    var body: some View {
        ZStack {
            KotobaBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if let summary {
                        SessionCompletionView(
                            summary: summary,
                            onRepeat: { replay() },
                            onNextLevel: { _ in replay() },
                            onClose: { dismiss() }
                        )
                    } else if !introSeen {
                        introView
                    } else if let drill {
                        exercise(drill)
                    } else {
                        emptyView
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("L'ultimo vagone")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsCloseButton {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                        .foregroundStyle(KotobaTheme.action)
                }
            }
        }
        .onAppear {
            levelBefore = ProgressionRules.visibleLevel(profileLevel: AbilityEngine.shared.profile.level, highest: ProgressionStore.highestLevel())
            planLimit = ProgressionRules.plan(for: .order, level: levelBefore, cardCount: cards.count).itemLimit
            startedAt = .now
            if served == 0, summary == nil { load() }
        }
        .sensoryFeedback(.selection, trigger: selected.count)
        .sensoryFeedback(.success, trigger: feedback == .correct)
    }

    // MARK: - Intro

    private var introView: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 10) {
                KotobaSeal(size: 34)
                Text("L'ultimo vagone")
                    .font(.system(.title2, design: .serif, weight: .semibold))
                    .foregroundStyle(KotobaTheme.primaryText)
            }

            Text("In giapponese i dettagli salgono sul treno prima, e l'azione — o il verdetto — chiude in fondo. Non è italiano all'indietro: è l'ordine delle idee.")
                .font(.body)
                .foregroundStyle(KotobaTheme.primaryText)

            VStack(alignment: .leading, spacing: 12) {
                stepLine(number: "1", title: "Italiano normale", text: "Io ieri al bar un caffè ho bevuto.")
                stepLine(number: "2", title: "Stesse parole, ordine giapponese", text: "Io ieri al bar caffè bevuto.")
                Label("La 2 non è italiano corretto: serve solo a vedere l'ordine.", systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
                stepLine(number: "3", title: "Giapponese", text: "わたしは きのう バーで コーヒーを のんだ。")
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(KotobaTheme.surface)
            )

            Text("Si allena un passo per volta, con le parole che hai già. Il verbo in fondo è l'unica regola ferma: il resto può muoversi.")
                .font(.callout)
                .foregroundStyle(KotobaTheme.secondaryText)

            VStack(alignment: .leading, spacing: 8) {
                Text("I cinque passi")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                ForEach(1...5, id: \.self) { step in
                    Button {
                        store.select(step: step)
                        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                            introSeen = true
                        }
                        load()
                    } label: {
                        HStack(spacing: 10) {
                            Text("\(step). \(OrderStore.title(for: step))")
                                .font(.callout)
                                .foregroundStyle(KotobaTheme.primaryText)
                            Spacer()
                            Text("\(store.clean(for: step))/5")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(KotobaTheme.secondaryText)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(KotobaTheme.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("Il quinto, «Prima di cosa», è il più delicato: la descrizione sale davanti al nome, come un'etichetta lunga attaccata davanti.")
                .font(.footnote)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                    introSeen = true
                }
                load()
            } label: {
                Text("Ho capito")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)

            Button("Salta l'introduzione") {
                withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                    introSeen = true
                }
                load()
            }
            .font(.caption)
            .foregroundStyle(KotobaTheme.secondaryText)
            .frame(maxWidth: .infinity)
        }
    }

    private func stepLine(number: String, title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("\(number). \(title)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KotobaTheme.secondaryText)
            Text(text)
                .font(.system(.body, design: .serif))
                .foregroundStyle(KotobaTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Esercizio

    private func exercise(_ drill: OrderDrill) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Menu {
                    ForEach(1...5, id: \.self) { step in
                        Button("\(step). \(OrderStore.title(for: step))") {
                            store.select(step: step)
                            load()
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("Passo \(drill.step)")
                        Image(systemName: "chevron.down")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                }
                Spacer()
                Text("\(store.clean(for: drill.step))/5")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(KotobaTheme.secondaryText)
            }

            Text("Rimetti i pezzi nell'ordine giusto.")
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)

            threePass(drill)

            HStack {
                Label("Il tuo ordine", systemImage: "train.side.front.car")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Spacer()
                if !selected.isEmpty {
                    Button("Svuota") {
                        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) { selected = [] }
                        feedback = nil
                    }
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
                }
            }

            selectedRow

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 10)], spacing: 10) {
                ForEach(remaining(drill)) { piece in
                    OrderPieceButton(piece: piece, tint: tint(for: piece.role)) {
                        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                            selected.append(piece)
                        }
                        feedback = nil
                    }
                }
            }

            Button {
                check(drill)
            } label: {
                Text("Controlla")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .tint(KotobaTheme.action)
            .disabled(selected.count != drill.pieces.count)
            .opacity(selected.count == drill.pieces.count ? 1 : 0.55)

            if let feedback {
                feedbackView(feedback, drill: drill)
            }

            Text("Frase dalla tua carta: \(drill.italianNormal)")
                .font(.caption2)
                .foregroundStyle(KotobaTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 14) {
                Button {
                    speech.speak(kana: drill.japaneseKana)
                } label: {
                    Label("Ascolta", systemImage: speech.isSpeaking ? "speaker.wave.2.fill" : "speaker.wave.2")
                        .font(.caption)
                }
                .foregroundStyle(KotobaTheme.action)

                Button {
                    load()
                } label: {
                    Label("Un altro", systemImage: "arrow.triangle.2.circlepath")
                        .font(.caption)
                }
                .foregroundStyle(KotobaTheme.secondaryText)
            }
        }
    }

    private func threePass(_ drill: OrderDrill) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("Italiano")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Text(drill.italianNormal)
                    .font(.system(.callout, design: .serif))
                    .foregroundStyle(KotobaTheme.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                Text("Ordine")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Text(drill.italianReversed)
                    .font(.system(.callout, design: .serif))
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Label("Non è italiano: è solo l'ordine", systemImage: "info.circle")
                .font(.caption2)
                .foregroundStyle(KotobaTheme.secondaryText)
            HStack(spacing: 8) {
                Text("Giapponese")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Text(drill.japaneseRomaji)
                    .font(.system(.callout, design: .default, weight: .medium))
                    .foregroundStyle(KotobaTheme.primaryText)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(KotobaTheme.surface)
        )
    }

    private var selectedRow: some View {
        Group {
            if selected.isEmpty {
                Text("Tocca i pezzi qui sotto, uno alla volta.")
                    .font(.callout)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
                    .padding(.horizontal, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(KotobaTheme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(KotobaTheme.border, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            )
                    )
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(Array(selected.enumerated()), id: \.element.id) { index, piece in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(piece.kana)
                                    .font(.system(.body, weight: .medium))
                                Text(piece.romaji)
                                    .font(.caption2)
                                    .opacity(0.75)
                            }
                            .foregroundStyle(KotobaTheme.primaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(tint(for: piece.role).opacity(0.14))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(tint(for: piece.role).opacity(0.4), lineWidth: 1)
                            )
                            .onTapGesture {
                                withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
                                    selected.remove(at: index)
                                }
                                feedback = nil
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private func feedbackView(_ feedback: OrderFeedback, drill: OrderDrill) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            switch feedback {
            case .correct:
                Label("Perfetto: l'ultimo pezzo chiude la frase.", systemImage: "checkmark.circle")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(KotobaTheme.correct)
                Text("Ordine più comune: \(drill.commonLine)")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            case .almost:
                Label("Quasi: l'ultimo pezzo deve chiudere.", systemImage: "arrow.uturn.backward.circle")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(KotobaTheme.secondaryText)
                Text("Ordine più comune: \(drill.commonLine)")
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
            case .wrong:
                Label("Rimetti i pezzi: manca qualcosa.", systemImage: "arrow.uturn.backward.circle")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(KotobaTheme.secondaryText)
            }

            HStack(spacing: 12) {
                if feedback == .correct || feedback == .almost {
                    Button {
                        next(drill)
                    } label: {
                        Text("Prossimo")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)
                } else {
                    Button {
                        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) { selected = [] }
                        self.feedback = nil
                    } label: {
                        Text("Riprova")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(KotobaTheme.action)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(KotobaTheme.surface)
        )
    }

    private var emptyView: some View {
        VStack(alignment: .leading, spacing: 12) {
            KotobaSeal(size: 40)
            Text("Ti servono almeno due carte con più pezzi.")
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundStyle(KotobaTheme.primaryText)
            Text("Cattura una frase, introducila, poi torna qui: i pezzi verranno dalle parole che conosci già.")
                .font(.callout)
                .foregroundStyle(KotobaTheme.secondaryText)
        }
    }

    // MARK: - Logica

    private func load() {
        if summary != nil { return }
        if let fixedCard {
            drill = OrderEngine.drill(for: fixedCard)
            selected = []
            feedback = nil
            return
        }
        guard served < planLimit else {
            finish()
            return
        }
        let all = OrderEngine.drills(from: cards)
        let current = store.currentStep
        let unseen = all.filter { !store.seen.contains($0.id.uuidString) }
        let matching = unseen.filter { $0.step <= current }
        drill = (matching.isEmpty ? unseen : matching).randomElement() ?? all.randomElement()
        if drill != nil { served += 1 }
        selected = []
        feedback = nil
    }

    private func check(_ drill: OrderDrill) {
        let result = OrderEngine.feedback(selected, in: drill)
        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
            feedback = result
        }
        store.record(step: drill.step, clean: result == .correct)
        if result == .correct { correct += 1 }
    }

    private func next(_ drill: OrderDrill) {
        store.markSeen(drill.id)
        withAnimation(KotobaMotion.animation(reduceMotion: reduceMotion)) {
            self.drill = nil
            selected = []
            feedback = nil
        }
        load()
    }

    private func finish() {
        summary = ProgressionRules.makeSummary(
            activity: .order,
            levelBefore: levelBefore,
            correct: correct,
            total: max(1, served),
            duration: Date.now.timeIntervalSince(startedAt)
        )
    }

    private func replay() {
        served = 0
        correct = 0
        summary = nil
        startedAt = .now
        load()
    }

    private func remaining(_ drill: OrderDrill) -> [OrderPiece] {
        let chosen = Set(selected.map(\.id))
        return drill.pieces.filter { !chosen.contains($0.id) }
    }

    private func tint(for role: OrderRole) -> Color {
        switch role {
        case .action: KotobaTheme.action
        case .particle, .tail: KotobaTheme.correct
        case .who: KotobaTheme.primaryText
        default: KotobaTheme.secondaryText
        }
    }
}

private struct OrderPieceButton: View {
    let piece: OrderPiece
    let tint: Color
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    Text(piece.role.label)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(tint)
                    Spacer(minLength: 0)
                }
                Text(piece.kana)
                    .font(.system(.title3, weight: .medium))
                    .foregroundStyle(KotobaTheme.primaryText)
                Text(piece.romaji)
                    .font(.caption)
                    .foregroundStyle(KotobaTheme.secondaryText)
                Text(piece.meaning)
                    .font(.caption2)
                    .foregroundStyle(KotobaTheme.secondaryText)
                    .lineLimit(1)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(KotobaTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(tint.opacity(0.35), lineWidth: 1)
            )
        }
        .buttonStyle(KotobaPressStyle())
        .accessibilityLabel("\(piece.role.label): \(piece.romaji), \(piece.meaning)")
    }
}

#Preview {
    WordOrderView(showsCloseButton: true)
        .modelContainer(for: Card.self, inMemory: true)
}
