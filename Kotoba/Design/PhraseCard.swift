import SwiftUI

// Stile delle tile Hajime: superficie piena, testo forte, etichetta mono, bottone a pillola.
enum PhraseCardTone: Equatable {
    case paper, blue, pink, lime, lavender

    var background: Color {
        switch self {
        case .paper: return KotobaTheme.surface
        case .blue: return Color(light: 0x466CFF, dark: 0x3148B8)
        case .pink: return Color(light: 0xD9588B, dark: 0xB34570)
        case .lime: return Color(light: 0xD8F36B, dark: 0xB9D45A)
        case .lavender: return Color(light: 0xECE6FF, dark: 0x3A3550)
        }
    }

    var foreground: Color {
        switch self {
        case .paper: return KotobaTheme.primaryText
        case .blue, .pink: return .white
        case .lime: return Color(light: 0x111011, dark: 0x111011)
        case .lavender: return Color(light: 0x111011, dark: 0xF7F6F4)
        }
    }

    var accent: Color {
        switch self {
        case .paper: return KotobaTheme.action
        default: return foreground
        }
    }

    var hasBorder: Bool { self == .paper }
}

struct PhraseCard: View {
    let romaji: String
    let kana: String?
    let translation: String
    var isPhraseOfTheDay = false
    var badge: String? = nil
    var typewriter = false
    var tone: PhraseCardTone = .paper
    var onTap: (() -> Void)? = nil
    var ctaTitle: String? = nil
    var onCTA: (() -> Void)? = nil

    private var label: String {
        if isPhraseOfTheDay { return "FRASE DEL GIORNO" }
        return badge ?? "CARTA"
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if let kana, let glyph = kana.first {
                Text(String(glyph))
                    .font(KotobaTheme.japaneseSerif(150, relativeTo: .largeTitle))
                    .foregroundStyle(tone.foreground.opacity(0.12))
                    .offset(x: 18, y: -28)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 14) {
                if isPhraseOfTheDay || badge != nil {
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                            .fill(tone.accent)
                            .frame(width: 7, height: 7)

                        Text(label)
                            .font(KotobaTheme.mono(10.5, relativeTo: .caption2).weight(.bold))
                            .tracking(1.1)
                            .foregroundStyle(tone.foreground)

                        Spacer(minLength: 0)
                    }
                }

                if typewriter {
                    TypewriterText(
                        text: romaji,
                        font: KotobaTheme.sans(36, relativeTo: .largeTitle).weight(.bold),
                        color: tone.foreground
                    )
                } else {
                    Text(romaji)
                        .font(KotobaTheme.sans(36, relativeTo: .largeTitle).weight(.bold))
                        .foregroundStyle(tone.foreground)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let kana, !kana.isEmpty {
                    Text(kana)
                        .font(KotobaTheme.japaneseSerif(23, relativeTo: .title3))
                        .foregroundStyle(tone.foreground.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(translation)
                    .font(KotobaTheme.sans(17, relativeTo: .body))
                    .foregroundStyle(tone.foreground.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)

                if let ctaTitle, let onCTA {
                    Button {
                        KotobaHaptics.play(.light)
                        onCTA()
                    } label: {
                        HStack(spacing: 8) {
                            Text(ctaTitle)
                            Image(systemName: "arrow.up.right")
                                .font(.caption.weight(.bold))
                        }
                        .font(KotobaTheme.sans(15, relativeTo: .subheadline).weight(.semibold))
                        .foregroundStyle(tone.background)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(tone.foreground, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
            .padding(22)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            tone.background,
            in: RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
        .overlay {
            if tone.hasBorder {
                RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous)
                    .strokeBorder(KotobaTheme.border, lineWidth: 1.5)
            }
        }
        .shadow(color: KotobaTheme.cardShadow, radius: 10, x: 0, y: 4)
        .contentShape(RoundedRectangle(cornerRadius: KotobaTheme.cardRadius, style: .continuous))
        .onTapGesture {
            if onTap != nil {
                KotobaHaptics.play(.soft)
            }
            onTap?()
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ZStack {
        KotobaBackground()
        ScrollView {
            VStack(spacing: 16) {
                PhraseCard(
                    romaji: "nani yatten no",
                    kana: "なにやってんの",
                    translation: "Ma che stai facendo?",
                    isPhraseOfTheDay: true,
                    tone: .blue
                )
                PhraseCard(
                    romaji: "ohayō",
                    kana: "おはよう",
                    translation: "Buongiorno",
                    badge: "NUOVA",
                    tone: .pink
                )
                PhraseCard(
                    romaji: "itadakimasu",
                    kana: "いただきます",
                    translation: "Buon appetito",
                    badge: "NUOVA",
                    tone: .lime
                )
            }
            .padding(KotobaTheme.margin)
        }
    }
}
