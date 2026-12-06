import SwiftUI

/// Contenitore di scorrimento dei quattro tab. Quando il tab torna attivo,
/// riporta il contenuto in cima; rispetta Riduci movimento.
struct TabScrollView<Content: View>: View {
    let tabIndex: Int
    @ObservedObject private var router = AppRouter.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let content: Content

    init(tabIndex: Int, @ViewBuilder content: () -> Content) {
        self.tabIndex = tabIndex
        self.content = content()
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                content
                    .id("tabTop")
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: router.selection) { _, newValue in
                guard newValue == tabIndex else { return }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                    proxy.scrollTo("tabTop", anchor: .top)
                }
            }
        }
    }
}
