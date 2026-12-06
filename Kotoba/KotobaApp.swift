import SwiftData
import SwiftUI
import UserNotifications

@MainActor
final class AppRouter: ObservableObject {
    static let shared = AppRouter()
    @Published var selection = 0

    func open(route: String) {
        switch route {
        case "quiz", "story", "word", "review": selection = 1
        case "capture": selection = 2
        case "patterns": selection = 3
        default: selection = 0
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let route = response.notification.request.content.userInfo["route"] as? String ?? "today"
        Task { @MainActor in
            AppRouter.shared.open(route: route)
        }
        completionHandler()
    }
}

@main
struct KotobaApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage("appAppearance") private var appearanceRaw = "system"
    private let container: ModelContainer
    @State private var storeError: String?

    private var preferredScheme: ColorScheme? {
        switch appearanceRaw {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    init() {
        FishConfig.bootstrapFromEnvironment()
        let schema = Schema([
            Card.self,
            BancoProgress.self,
            QuizAnswer.self,
            Piece.self,
            SentenceTry.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
            _storeError = State(initialValue: nil)
        } catch {
            let memoryConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            if let memoryContainer = try? ModelContainer(for: schema, configurations: [memoryConfiguration]) {
                container = memoryContainer
            } else {
                container = try! ModelContainer(for: schema, configurations: [memoryConfiguration])
            }
            _storeError = State(initialValue: "Non riesco ad aprire il database di Kotoba. L'app è partita in modalità temporanea: esporta un backup e riavviala. Dettaglio: \(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(preferredScheme)
                .alert(
                    "Database non disponibile",
                    isPresented: Binding(
                        get: { storeError != nil },
                        set: { if !$0 { storeError = nil } }
                    )
                ) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(storeError ?? "")
                }
        }
        .modelContainer(container)
    }
}
