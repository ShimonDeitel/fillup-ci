import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var purchases: PurchaseManager
    @AppStorage("fillup_haptics_enabled") private var hapticsEnabled: Bool = true
    /// Pro bonus feature: shake-to-jingle plays a coin-jingle haptic pattern
    /// when the device is shaken, as if physically rattling the jar.
    @AppStorage("fillup_shake_jingle_enabled") private var shakeJingleEnabled: Bool = true
    @AppStorage("fillup_default_goal") private var defaultGoal: Double = 100

    @State private var showingDeleteConfirm = false
    @State private var sheetMode: FillupSheetMode?

    var body: some View {
        NavigationStack {
            ZStack {
                FUTheme.backdrop.ignoresSafeArea()

                Form {
                    Section {
                        if purchases.isPro {
                            HStack {
                                Image(systemName: "checkmark.seal.fill").foregroundStyle(FUTheme.accentClay)
                                Text("Fillup Pro unlocked")
                                    .foregroundStyle(FUTheme.ink)
                            }
                        } else {
                            Button {
                                sheetMode = .paywall
                            } label: {
                                HStack {
                                    Image(systemName: "star.fill").foregroundStyle(FUTheme.accentClay)
                                    Text("Unlock Fillup Pro")
                                        .foregroundStyle(FUTheme.ink)
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(FUTheme.inkFaded)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .listRowBackground(FUTheme.surfaceRaised)

                    Section("Jars") {
                        ForEach(store.jars) { jar in
                            HStack {
                                Image(systemName: jar.style.symbolName)
                                    .foregroundStyle(FUTheme.accentClay)
                                Text(jar.name).foregroundStyle(FUTheme.ink)
                                Spacer()
                                Text(String(format: "$%.0f / $%.0f", jar.balance, jar.goalAmount))
                                    .font(.caption)
                                    .foregroundStyle(FUTheme.inkFaded)
                                Button {
                                    sheetMode = .editJar(jar)
                                } label: {
                                    Image(systemName: "pencil.circle").foregroundStyle(FUTheme.inkFaded)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("editJar_\(jar.name)")
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.deleteJar(jar.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .accessibilityIdentifier("deleteJarSwipe_\(jar.name)")
                            }
                        }

                        Button {
                            if store.canAddJar(isPro: purchases.isPro) {
                                sheetMode = .addJar
                            } else {
                                sheetMode = .paywall
                            }
                        } label: {
                            Label("Add Jar", systemImage: "plus.circle")
                                .foregroundStyle(FUTheme.accentClay)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("settingsAddJarButton")

                        if !purchases.isPro {
                            Text("\(store.jars.count)/\(Store.freeJarLimit) free jar used")
                                .font(.caption)
                                .foregroundStyle(FUTheme.inkFaded)
                        }
                    }
                    .listRowBackground(FUTheme.surfaceRaised)

                    Section("Preferences") {
                        HStack {
                            Text("Default new-jar goal")
                                .foregroundStyle(FUTheme.ink)
                            Spacer()
                            Text(String(format: "$%.0f", defaultGoal))
                                .foregroundStyle(FUTheme.inkFaded)
                        }
                        Stepper("", value: $defaultGoal, in: 10...5000, step: 10)
                            .labelsHidden()
                            .accessibilityIdentifier("defaultGoalStepper")

                        Toggle(isOn: $hapticsEnabled) {
                            Label("Haptics", systemImage: "hand.tap.fill")
                                .foregroundStyle(FUTheme.ink)
                        }
                        .tint(FUTheme.accentClay)
                        .accessibilityIdentifier("hapticsToggle")
                        .onChange(of: hapticsEnabled) { _, newValue in
                            Haptics.enabled = newValue
                        }

                        if purchases.isPro {
                            Toggle(isOn: $shakeJingleEnabled) {
                                Label("Shake to hear coins jingle", systemImage: "waveform")
                                    .foregroundStyle(FUTheme.ink)
                            }
                            .tint(FUTheme.accentClay)
                            .accessibilityIdentifier("shakeJingleToggle")
                        } else {
                            Text("Pro unlocks shake-to-jingle: rattle your phone to hear your jar's coins.")
                                .font(.caption)
                                .foregroundStyle(FUTheme.inkFaded)
                        }
                    }
                    .listRowBackground(FUTheme.surfaceRaised)

                    Section("Support") {
                        Button {
                            Task { await purchases.restore() }
                        } label: {
                            Label("Restore Purchases", systemImage: "arrow.clockwise")
                                .foregroundStyle(FUTheme.ink)
                        }
                        .buttonStyle(.plain)

                        Link(destination: URL(string: "https://shimondeitel.github.io/fillup-site/privacy.html")!) {
                            Label("Privacy Policy", systemImage: "hand.raised.fill")
                                .foregroundStyle(FUTheme.ink)
                        }
                        Link(destination: URL(string: "https://shimondeitel.github.io/fillup-site/support.html")!) {
                            Label("Support", systemImage: "questionmark.circle")
                                .foregroundStyle(FUTheme.ink)
                        }
                        Link(destination: URL(string: "mailto:s0533495227@gmail.com")!) {
                            Label("Contact Support", systemImage: "envelope.fill")
                                .foregroundStyle(FUTheme.ink)
                        }
                        HStack {
                            Text("Version").foregroundStyle(FUTheme.ink)
                            Spacer()
                            Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                                .foregroundStyle(FUTheme.inkFaded)
                        }
                    }
                    .listRowBackground(FUTheme.surfaceRaised)

                    Section {
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Label("Delete All Data", systemImage: "trash.fill")
                        }
                        .buttonStyle(.plain)
                    }
                    .listRowBackground(FUTheme.surfaceRaised)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .toolbar { EditButton() }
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
                case .addEntry:
                    EmptyView()
                }
            }
            .alert("Delete All Data?", isPresented: $showingDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete Everything", role: .destructive) {
                    store.deleteAllData()
                }
            } message: {
                Text("This permanently removes every jar and entry. This cannot be undone.")
            }
        }
        .dismissKeyboardOnTap()
    }
}

#Preview {
    SettingsView()
        .environmentObject(Store())
        .environmentObject(PurchaseManager())
}
