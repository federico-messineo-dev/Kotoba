import SwiftUI

// Timbro discreto dell'app: il carattere 言 (parola) dentro un sigillo caldo.
struct KotobaSeal: View {
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(KotobaTheme.review.opacity(0.10))
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .strokeBorder(KotobaTheme.review.opacity(0.65), lineWidth: 1)
            Text("言")
                .font(.system(size: size * 0.52, weight: .semibold, design: .serif))
                .foregroundStyle(KotobaTheme.review)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("Kotoba")
    }
}
