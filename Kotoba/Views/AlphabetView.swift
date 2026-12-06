import SwiftUI

// Un carattere alla volta, da una parola che conosco. Nessuna lezione separata.
struct AlphabetView: View {
    private struct KanaItem: Identifiable {
        let id: String
        let kana: String
        let romaji: String
    }

    private static let hiragana: [KanaItem] = [
        .init(id: "a", kana: "あ", romaji: "a"), .init(id: "i", kana: "い", romaji: "i"),
        .init(id: "u", kana: "う", romaji: "u"), .init(id: "e", kana: "え", romaji: "e"),
        .init(id: "o", kana: "お", romaji: "o"), .init(id: "ka", kana: "か", romaji: "ka"),
        .init(id: "ki", kana: "き", romaji: "ki"), .init(id: "ku", kana: "く", romaji: "ku"),
        .init(id: "ke", kana: "け", romaji: "ke"), .init(id: "ko", kana: "こ", romaji: "ko"),
        .init(id: "sa", kana: "さ", romaji: "sa"), .init(id: "shi", kana: "し", romaji: "shi"),
        .init(id: "su", kana: "す", romaji: "su"), .init(id: "se", kana: "せ", romaji: "se"),
        .init(id: "so", kana: "そ", romaji: "so"), .init(id: "ta", kana: "た", romaji: "ta"),
        .init(id: "chi", kana: "ち", romaji: "chi"), .init(id: "tsu", kana: "つ", romaji: "tsu"),
        .init(id: "te", kana: "て", romaji: "te"), .init(id: "to", kana: "と", romaji: "to"),
        .init(id: "na", kana: "な", romaji: "na"), .init(id: "ni", kana: "に", romaji: "ni"),
        .init(id: "nu", kana: "ぬ", romaji: "nu"), .init(id: "ne", kana: "ね", romaji: "ne"),
        .init(id: "no", kana: "の", romaji: "no"), .init(id: "ha", kana: "は", romaji: "ha"),
        .init(id: "hi", kana: "ひ", romaji: "hi"), .init(id: "fu", kana: "ふ", romaji: "fu"),
        .init(id: "he", kana: "へ", romaji: "he"), .init(id: "ho", kana: "ほ", romaji: "ho"),
        .init(id: "ma", kana: "ま", romaji: "ma"), .init(id: "mi", kana: "み", romaji: "mi"),
        .init(id: "mu", kana: "む", romaji: "mu"), .init(id: "me", kana: "め", romaji: "me"),
        .init(id: "mo", kana: "も", romaji: "mo"), .init(id: "ya", kana: "や", romaji: "ya"),
        .init(id: "yu", kana: "ゆ", romaji: "yu"), .init(id: "yo", kana: "よ", romaji: "yo"),
        .init(id: "ra", kana: "ら", romaji: "ra"), .init(id: "ri", kana: "り", romaji: "ri"),
        .init(id: "ru", kana: "る", romaji: "ru"), .init(id: "re", kana: "れ", romaji: "re"),
        .init(id: "ro", kana: "ろ", romaji: "ro"), .init(id: "wa", kana: "わ", romaji: "wa"),
        .init(id: "wo", kana: "を", romaji: "wo"), .init(id: "n", kana: "ん", romaji: "n")
    ]

    private static let katakana: [KanaItem] = [
        .init(id: "a", kana: "ア", romaji: "a"), .init(id: "i", kana: "イ", romaji: "i"),
        .init(id: "u", kana: "ウ", romaji: "u"), .init(id: "e", kana: "エ", romaji: "e"),
        .init(id: "o", kana: "オ", romaji: "o"), .init(id: "ka", kana: "カ", romaji: "ka"),
        .init(id: "ki", kana: "キ", romaji: "ki"), .init(id: "ku", kana: "ク", romaji: "ku"),
        .init(id: "ke", kana: "ケ", romaji: "ke"), .init(id: "ko", kana: "コ", romaji: "ko"),
        .init(id: "sa", kana: "サ", romaji: "sa"), .init(id: "shi", kana: "シ", romaji: "shi"),
        .init(id: "su", kana: "ス", romaji: "su"), .init(id: "se", kana: "セ", romaji: "se"),
        .init(id: "so", kana: "ソ", romaji: "so"), .init(id: "ta", kana: "タ", romaji: "ta"),
        .init(id: "chi", kana: "チ", romaji: "chi"), .init(id: "tsu", kana: "ツ", romaji: "tsu"),
        .init(id: "te", kana: "テ", romaji: "te"), .init(id: "to", kana: "ト", romaji: "to"),
        .init(id: "na", kana: "ナ", romaji: "na"), .init(id: "ni", kana: "ニ", romaji: "ni"),
        .init(id: "nu", kana: "ヌ", romaji: "nu"), .init(id: "ne", kana: "ネ", romaji: "ne"),
        .init(id: "no", kana: "ノ", romaji: "no"), .init(id: "ha", kana: "ハ", romaji: "ha"),
        .init(id: "hi", kana: "ヒ", romaji: "hi"), .init(id: "fu", kana: "フ", romaji: "fu"),
        .init(id: "he", kana: "ヘ", romaji: "he"), .init(id: "ho", kana: "ホ", romaji: "ho"),
        .init(id: "ma", kana: "マ", romaji: "ma"), .init(id: "mi", kana: "ミ", romaji: "mi"),
        .init(id: "mu", kana: "ム", romaji: "mu"), .init(id: "me", kana: "メ", romaji: "me"),
        .init(id: "mo", kana: "モ", romaji: "mo"), .init(id: "ya", kana: "ヤ", romaji: "ya"),
        .init(id: "yu", kana: "ユ", romaji: "yu"), .init(id: "yo", kana: "ヨ", romaji: "yo"),
        .init(id: "ra", kana: "ラ", romaji: "ra"), .init(id: "ri", kana: "リ", romaji: "ri"),
        .init(id: "ru", kana: "ル", romaji: "ru"), .init(id: "re", kana: "レ", romaji: "re"),
        .init(id: "ro", kana: "ロ", romaji: "ro"), .init(id: "wa", kana: "ワ", romaji: "wa"),
        .init(id: "wo", kana: "ヲ", romaji: "wo"), .init(id: "n", kana: "ン", romaji: "n")
    ]

    @StateObject private var speech = SpeechService()
    @State private var katakanaMode = false
    @AppStorage("alphabetSeenHiragana") private var seenHiragana = ""
    @AppStorage("alphabetSeenKatakana") private var seenKatakana = ""

    private var items: [KanaItem] {
        katakanaMode ? Self.katakana : Self.hiragana
    }

    private var seen: Set<String> {
        Set((katakanaMode ? seenKatakana : seenHiragana).split(separator: ",").map(String.init))
    }

    var body: some View {
        List {
            Section {
                Picker("Alfabeto", selection: $katakanaMode) {
                    Text("Hiragana").tag(false)
                    Text("Katakana").tag(true)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(items) { item in
                    HStack(spacing: 14) {
                        Text(item.kana)
                            .font(.system(size: 34, weight: .medium))
                            .frame(width: 54)
                            .foregroundStyle(KotobaTheme.primaryText)
                            .onTapGesture {
                                speech.speak(kana: item.kana)
                            }
                        Text(item.romaji)
                            .font(.body)
                            .foregroundStyle(KotobaTheme.secondaryText)
                        Spacer()
                        Button {
                            toggle(item)
                        } label: {
                            Image(systemName: seen.contains(item.kana) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(seen.contains(item.kana) ? KotobaTheme.correct : KotobaTheme.secondaryText)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(seen.contains(item.kana) ? "Già visto" : "Segna come visto")
                    }
                }
            } header: {
                Text("Un carattere alla volta. Toccalo per sentirlo.")
            } footer: {
                Text("Non è una lezione: sono i suoni che hai già incontrato. \(seen.count) visti.")
            }
        }
        .navigationTitle("Alfabeto")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func toggle(_ item: KanaItem) {
        var current = seen
        if current.contains(item.kana) {
            current.remove(item.kana)
        } else {
            current.insert(item.kana)
        }
        let joined = current.sorted().joined(separator: ",")
        if katakanaMode {
            seenKatakana = joined
        } else {
            seenHiragana = joined
        }
    }
}
