import Foundation
import Testing
@testable import Kotoba

@Suite("Provider AI")
struct AIProviderTests {
    private static func memoryDefaults() -> UserDefaults {
        let defaults = UserDefaults(suiteName: "ai-provider-tests")!
        defaults.removePersistentDomain(forName: "ai-provider-tests")
        return defaults
    }

    @Test func defaultsMatchTheSelectedProvider() {
        let defaults = Self.memoryDefaults()
        let deepSeek = AIConfiguration.current(defaults: defaults)
        #expect(deepSeek.provider == .deepSeek)
        #expect(deepSeek.model == DeepSeekConfig.model)

        defaults.set(AIProvider.freeLLMAPI.rawValue, forKey: "aiProvider")
        defaults.set(AIProvider.freeLLMAPI.defaultEndpoint, forKey: "deepSeekEndpoint")
        defaults.set(AIProvider.freeLLMAPI.defaultModel, forKey: "deepSeekModel")

        let free = AIConfiguration.current(defaults: defaults)
        #expect(free.provider == .freeLLMAPI)
        #expect(free.model == "auto")
    }

    @Test func providersUseSeparateKeychainAccounts() {
        #expect(AIProvider.deepSeek.keychainAccount != AIProvider.freeLLMAPI.keychainAccount)
        #expect(KeychainStore.forProvider(.deepSeek).account == "deepseek-api-key")
        #expect(KeychainStore.forProvider(.freeLLMAPI).account == "freellmapi-api-key")
    }

    @Test func onlyDeepSeekSendsThinking() {
        let defaults = Self.memoryDefaults()
        let deepSeek = AIConfiguration.current(defaults: defaults)
        #expect(deepSeek.chatBody(messages: [], maxTokens: 10)["thinking"] != nil)

        defaults.set(AIProvider.freeLLMAPI.rawValue, forKey: "aiProvider")
        defaults.set(AIProvider.freeLLMAPI.defaultEndpoint, forKey: "deepSeekEndpoint")

        let free = AIConfiguration.current(defaults: defaults)
        let body = free.chatBody(messages: [], maxTokens: 10)
        #expect(body["thinking"] == nil)
        #expect(body["response_format"] != nil)
    }
}
