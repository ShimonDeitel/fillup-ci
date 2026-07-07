import SwiftUI

struct JarListView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var purchases: PurchaseManager
    @AppStorage("fillup_shake_jingle_enabled") private var shakeJingleEnabled: Bool = true

    @State private var sheetMode: FillupSheetMode?
    @State private var deletingJar: Jar?
    @State private var celebratingJarName: String?
    @State private var selectedJarID: UUID?
    @State private var jingling = false

    private var selectedJar: Jar? {
        if let id = selectedJarID, let jar = store.jars.first(where: { $0.id == id }) {
            return jar
        }
        return store.jars.first
    }

    var body: some View {
        NavigationStack {
            ZStack {
                FUTheme.backdrop.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack {
                            Text("Fillup")
                                .font(FUTheme.titleFont)
                                .foregroundStyle(FUTheme.ink)
                            Spacer()
                            Button {
                                if store.canAddJar(isPro: purchases.isPro) {
                                    sheetMode = .addJar
                                } else {
                                    sheetMode = .paywall
                                }
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(FUTheme.accentClay)
                            }
                            .accessibilityIdentifier("addJarButton")
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 8)

                        if store.jars.isEmpty {
                            emptyState
                        } else {
                            if store.jars.count > 1 {
                                jarSelector
                            }

                            if let jar = selectedJar {
                                JarVisualCard(jar: jar) {
                                    if store.canAddEntry(to: jar.id, isPro: purchases.isPro) {
                                        sheetMode = .addEntry(jar)
                                    } else {
                                        sheetMode = .paywall
                                    }
                                }
                                .padding(.horizontal, 18)

                                HistorySection(
                                    jar: jar,
                                    isPro: purchases.isPro,
                                    onDelete: { entryID in
                                        store.deleteEntry(entryID, from: jar.id)
                                    }
                                )
                                .padding(.horizontal, 18)
                            }
                        }
                    }
                    .padding(.bottom, 24)
                }

                if let name = celebratingJarName {
                    CelebrationOverlay(jarName: name)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }
            }
            .navigationBarHidden(true)
            .sheet(item: $sheetMode) { mode in
                switch mode {
                case .paywall:
                    PaywallView().environmentObject(purchases)
                case .addJar, .editJar:
                    JarEditSheet(mode: mode) { name, style, goal in
                        switch mode {
                        case .addJar:
                            store.addJar(name: name, style: style, goalAmount: goal, isPro: purchases.isPro)
                        case .editJar(let jar):
                            store.updateJar(jar.id, name: name, style: style, goalAmount: goal)
                        default:
                            break
                        }
                    }
                case .addEntry(let jar):
                    EntryAddSheet(jar: jar) { amount, date, note in
                        let wasFull = jar.isFull
                        store.addEntry(to: jar.id, amount: amount, date: date, note: note, isPro: purchases.isPro)
                        if let refreshed = store.jars.first(where: { $0.id == jar.id }), refreshed.isFull, !wasFull {
                            Haptics.success()
                            celebratingJarName = refreshed.name
                            Task {
                                try? await Task.sleep(nanoseconds: 2_400_000_000)
                                withAnimation { celebratingJarName = nil }
                            }
                        } else {
                            Haptics.light()
                        }
                    }
                }
            }
            .confirmationDialog(
                "Remove \(deletingJar?.name ?? "Jar")?",
                isPresented: Binding(
                    get: { deletingJar != nil },
                    set: { if !$0 { deletingJar = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Remove", role: .destructive) {
                    if let deletingJar {
                        store.deleteJar(deletingJar.id)
                    }
                    deletingJar = nil
                }
                Button("Cancel", role: .cancel) { deletingJar = nil }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .fillupShakeDetected)) { _ in
            guard purchases.isPro, shakeJingleEnabled, !jingling else { return }
            jingling = true
            CoinJingle.play()
            Task {
                try? await Task.sleep(nanoseconds: 700_000_000)
                jingling = false
            }
        }
    }

    private var jarSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(store.jars) { jar in
                    Button {
                        selectedJarID = jar.id
                    } label: {
                        Text(jar.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(jar.id == (selectedJar?.id) ? Color.white : FUTheme.ink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(jar.id == (selectedJar?.id) ? FUTheme.accentClay : FUTheme.surfaceRaised)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("jarChip_\(jar.name)")
                }
            }
            .padding(.horizontal, 18)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "cylinder.split.1x2")
                .font(.system(size: 34))
                .foregroundStyle(FUTheme.inkFaded)
            Text("No jars yet. Tap + to start your first jar.")
                .font(.subheadline)
                .foregroundStyle(FUTheme.inkFaded)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

// MARK: - The literal jar fill visual

private struct JarVisualCard: View {
    let jar: Jar
    let onLogTap: () -> Void

    @State private var wobble = false

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(jar.name)
                        .font(.headline)
                        .foregroundStyle(FUTheme.ink)
                    Text(jar.style.rawValue)
                        .font(.caption)
                        .foregroundStyle(FUTheme.inkFaded)
                }
                Spacer()
                Image(systemName: jar.style.symbolName)
                    .foregroundStyle(FUTheme.accentClay)
            }

            JarShape(progress: jar.progress, wobble: wobble)
                .frame(height: 220)
                .onAppear {
                    withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                        wobble = true
                    }
                }

            VStack(spacing: 4) {
                Text(String(format: "$%.2f", jar.balance))
                    .font(FUTheme.displayFont)
                    .foregroundStyle(FUTheme.ink)
                Text(jar.isFull
                     ? "Goal reached!"
                     : String(format: "$%.2f to go (goal $%.0f)", jar.remaining, jar.goalAmount))
                    .font(.subheadline)
                    .foregroundStyle(FUTheme.inkFaded)

                if let days = jar.projectedDaysUntilFull {
                    Text("At your pace: full in about \(days) day\(days == 1 ? "" : "s")")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(FUTheme.mint)
                        .padding(.top, 2)
                }
            }

            Button(action: onLogTap) {
                Label("Log Cash", systemImage: "plus.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(FUTheme.accentClay)
                    .foregroundStyle(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("logCashButton")
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 20).fill(FUTheme.surfaceRaised))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(FUTheme.rule, lineWidth: 1))
    }
}

/// Literal jar silhouette (rounded body, narrow neck, lid) with an animated
/// liquid fill level rising from the bottom, proportional to progress, and a
/// wavy meniscus at the top of the fill that gently wobbles. Pure vector
/// shapes, no images, no gradients-as-decoration beyond the flat fill color
/// ramp already defined in FUTheme.
struct JarShape: View {
    let progress: Double
    var wobble: Bool = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let jarWidth = min(w, h * 0.85)
            let jarHeight = h
            let neckWidth = jarWidth * 0.42
            let neckHeight = jarHeight * 0.12
            let bodyHeight = jarHeight - neckHeight
            let fillHeight = bodyHeight * progress

            ZStack {
                // Lid
                RoundedRectangle(cornerRadius: 6)
                    .fill(FUTheme.glassRim)
                    .frame(width: neckWidth * 1.25, height: neckHeight * 0.5)
                    .position(x: w / 2, y: neckHeight * 0.25)

                // Neck
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: neckWidth, height: neckHeight)
                    .position(x: w / 2, y: neckHeight)
                    .overlay(
                        Path { path in
                            let midX = w / 2
                            path.move(to: CGPoint(x: midX - neckWidth / 2, y: neckHeight * 0.5))
                            path.addLine(to: CGPoint(x: midX - neckWidth / 2, y: neckHeight))
                            path.addLine(to: CGPoint(x: midX + neckWidth / 2, y: neckHeight))
                            path.addLine(to: CGPoint(x: midX + neckWidth / 2, y: neckHeight * 0.5))
                        }
                        .stroke(FUTheme.glassRim, lineWidth: 3)
                    )

                // Jar body outline
                let bodyRect = CGRect(x: (w - jarWidth) / 2, y: neckHeight, width: jarWidth, height: bodyHeight)
                RoundedRectangle(cornerRadius: jarWidth * 0.22)
                    .fill(FUTheme.surface)
                    .frame(width: bodyRect.width, height: bodyRect.height)
                    .position(x: bodyRect.midX, y: bodyRect.midY)

                // Liquid fill, clipped to the jar body shape.
                RoundedRectangle(cornerRadius: jarWidth * 0.22)
                    .fill(FUTheme.surface)
                    .frame(width: bodyRect.width, height: bodyRect.height)
                    .position(x: bodyRect.midX, y: bodyRect.midY)
                    .overlay(
                        LiquidFill(fillHeight: fillHeight, totalHeight: bodyRect.height, wobble: wobble, color: FUTheme.fillColor(progress: progress))
                            .frame(width: bodyRect.width, height: bodyRect.height)
                            .position(x: bodyRect.midX, y: bodyRect.midY)
                            .clipShape(RoundedRectangle(cornerRadius: jarWidth * 0.22))
                    )

                // Jar body outline stroke on top.
                RoundedRectangle(cornerRadius: jarWidth * 0.22)
                    .strokeBorder(FUTheme.glassRim, lineWidth: 3)
                    .frame(width: bodyRect.width, height: bodyRect.height)
                    .position(x: bodyRect.midX, y: bodyRect.midY)
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
    }
}

private struct LiquidFill: View {
    let fillHeight: CGFloat
    let totalHeight: CGFloat
    var wobble: Bool
    let color: Color

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ZStack(alignment: .top) {
                color
                    .frame(height: max(0, fillHeight))
                if fillHeight > 4 {
                    MeniscusWave(color: color)
                        .frame(height: 10)
                        .offset(y: -5)
                        .offset(y: wobble ? -2 : 2)
                }
            }
        }
        .frame(height: totalHeight, alignment: .bottom)
    }
}

private struct MeniscusWave: View {
    let color: Color
    var body: some View {
        Capsule()
            .fill(color.opacity(0.6))
            .frame(height: 8)
    }
}

// MARK: - History log

private struct HistorySection: View {
    let jar: Jar
    let isPro: Bool
    let onDelete: (UUID) -> Void

    private var visibleEntries: [JarEntry] {
        jar.entries
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("History")
                    .font(.headline)
                    .foregroundStyle(FUTheme.ink)
                Spacer()
                if !isPro {
                    Text("\(jar.entries.count)/\(Store.freeHistoryLimit)")
                        .font(.caption)
                        .foregroundStyle(FUTheme.inkFaded)
                }
            }

            if visibleEntries.isEmpty {
                Text("No entries yet.")
                    .font(.subheadline)
                    .foregroundStyle(FUTheme.inkFaded)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 8) {
                    ForEach(visibleEntries) { entry in
                        EntryRow(entry: entry)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    onDelete(entry.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .accessibilityIdentifier("deleteEntrySwipe_\(entry.id.uuidString)")
                            }
                    }
                }
            }
        }
    }
}

private struct EntryRow: View {
    let entry: JarEntry

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        return f
    }()

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: entry.isDeposit ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                .foregroundStyle(entry.isDeposit ? FUTheme.mint : FUTheme.danger)

            VStack(alignment: .leading, spacing: 2) {
                Text(Self.dateFormatter.string(from: entry.date))
                    .font(.caption)
                    .foregroundStyle(FUTheme.inkFaded)
                if !entry.note.isEmpty {
                    Text(entry.note)
                        .font(.subheadline)
                        .foregroundStyle(FUTheme.ink)
                }
            }
            .accessibilityElement(children: .combine)

            Spacer()

            Text(String(format: "%@$%.2f", entry.isDeposit ? "+" : "-", abs(entry.amount)))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(entry.isDeposit ? FUTheme.mint : FUTheme.danger)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(FUTheme.surfaceRaised))
    }
}

// MARK: - Milestone celebration (vector-only, no emoji)

private struct CelebrationOverlay: View {
    let jarName: String
    @State private var burst = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()

            VStack(spacing: 16) {
                ZStack {
                    ForEach(0..<10, id: \.self) { i in
                        Circle()
                            .fill(FUTheme.fillColor(progress: Double(i) / 10.0))
                            .frame(width: 10, height: 10)
                            .offset(y: burst ? -70 : 0)
                            .rotationEffect(.degrees(Double(i) * 36))
                            .opacity(burst ? 0 : 1)
                    }
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(FUTheme.accentClay)
                }
                Text("\(jarName) is full!")
                    .font(FUTheme.titleFont)
                    .foregroundStyle(Color.white)
            }
            .padding(32)
            .background(RoundedRectangle(cornerRadius: 24).fill(FUTheme.ink.opacity(0.85)))
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.2)) {
                burst = true
            }
        }
    }
}

#Preview {
    JarListView()
        .environmentObject(Store())
        .environmentObject(PurchaseManager())
}
