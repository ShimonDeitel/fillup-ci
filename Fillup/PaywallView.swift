import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss
    @State private var purchasing = false

    var body: some View {
        NavigationStack {
            ZStack {
                FUTheme.backdrop.ignoresSafeArea()

                VStack(spacing: 24) {
                    Image(systemName: "cylinder.split.1x2.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(FUTheme.accentClay)
                        .padding(.top, 40)

                    Text("Fillup Pro")
                        .font(FUTheme.titleFont)
                        .foregroundStyle(FUTheme.ink)

                    VStack(alignment: .leading, spacing: 14) {
                        featureRow("square.stack.3d.up.fill", "Unlimited named jars")
                        featureRow("infinity", "Unlimited history entries")
                        featureRow("waveform", "Shake to hear the coins jingle")
                        featureRow("chart.line.uptrend.xyaxis", "Days-until-full pace projection")
                    }
                    .padding(.horizontal, 32)

                    Spacer()

                    Button {
                        purchasing = true
                        Task {
                            await purchases.purchase()
                            purchasing = false
                            if purchases.isPro { dismiss() }
                        }
                    } label: {
                        HStack {
                            if purchasing {
                                ProgressView().tint(Color.white)
                            } else {
                                Text(purchases.product.map { "Unlock for \($0.displayPrice)" } ?? "Unlock Pro")
                                    .font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(FUTheme.accentClay)
                        .foregroundStyle(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .disabled(purchasing || purchases.product == nil)
                    .padding(.horizontal, 24)

                    Button("Restore Purchases") {
                        Task { await purchases.restore() }
                    }
                    .buttonStyle(.plain)
                    .font(.footnote)
                    .foregroundStyle(FUTheme.inkFaded)
                    .padding(.bottom, 24)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(FUTheme.ink)
                }
            }
        }
    }

    private func featureRow(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(FUTheme.accentClay)
                .frame(width: 24)
            Text(text)
                .foregroundStyle(FUTheme.ink)
        }
    }
}

#Preview {
    PaywallView().environmentObject(PurchaseManager())
}
