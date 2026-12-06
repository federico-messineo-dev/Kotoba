import Foundation
import Testing
@testable import Kotoba

@Suite("Frase e quiz")
struct SentenceQuizTests {
    @Test func sentenceFeedbackDecodesTheExactSchema() throws {
        let json = """
        {"esito":"ok","capito":"Hai detto che vuoi andare.","versione_naturale":{"romaji":"ikitai","kana":"いきたい","traduzione_it":"voglio andare"},"pezzo_nuovo":{"id":"tai","romaji":"tai","kana":"たい","spiegazione_it":"voglia","esempio":{"romaji":"ikitai","kana":"いきたい","italiano":"voglio andare"},"tipo":"ausiliare"},"ho_lasciato_stare":"","incoraggiamento":"Bene."}
        """
        let value = try JSONDecoder().decode(SentenceFeedback.self, from: Data(json.utf8))
        #expect(value.isValid)
        #expect(value.versioneNaturale.romaji == "ikitai")
        #expect(!value.pezzoNuovo.isNone)
    }

    @Test @MainActor func quizBuildsThreeQuestionsWithOneCorrectOption() {
        let questions = QuizEngine.make(banco: BancoStore.all)
        #expect(questions.count == 3)
        for question in questions {
            #expect(question.options.count >= 2)
            #expect(question.options.filter(\.isCorrect).count == 1)
            #expect(question.options.contains { $0.text == question.correctText })
        }
    }
}
