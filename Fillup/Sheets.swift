import SwiftUI

/// One unified sheet enum per screen — stacking multiple `.sheet(item:)` or
/// `.alert(...)` modifiers on the same view is a known SwiftUI bug (only the
/// last-declared one reliably fires). Route every sheet through this enum.
enum FillupSheetMode: Identifiable {
    case addJar
    case editJar(Jar)
    case addEntry(Jar)
    case paywall

    var id: String {
        switch self {
        case .addJar: return "addJar"
        case .editJar(let jar): return "editJar-\(jar.id.uuidString)"
        case .addEntry(let jar): return "addEntry-\(jar.id.uuidString)"
        case .paywall: return "paywall"
        }
    }
}

struct JarEditSheet: View {
    let mode: FillupSheetMode
    let onSave: (String, JarStyle, Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var style: JarStyle
    @State private var goalText: String

    init(mode: FillupSheetMode, onSave: @escaping (String, JarStyle, Double) -> Void) {
        self.mode = mode
        self.onSave = onSave
        switch mode {
        case .editJar(let jar):
            _name = State(initialValue: jar.name)
            _style = State(initialValue: jar.style)
            _goalText = State(initialValue: String(format: "%.0f", jar.goalAmount))
        default:
            _name = State(initialValue: "")
            _style = State(initialValue: .coinJar)
            _goalText = State(initialValue: "100")
        }
    }

    private var title: String {
        if case .editJar = mode { return "Edit Jar" }
        return "New Jar"
    }

    private var goalValue: Double {
        Double(goalText) ?? 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Jar") {
                    TextField("Name (e.g. Vacation Jar)", text: $name)
                        .accessibilityIdentifier("jarNameField")

                    Picker("Style", selection: $style) {
                        ForEach(JarStyle.allCases) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }
                    .accessibilityIdentifier("jarStylePicker")
                }
                Section("Goal") {
                    HStack {
                        Text("$")
                            .foregroundStyle(FUTheme.inkFaded)
                        TextField("100", text: $goalText)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("jarGoalField")
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(name, style, goalValue)
                        dismiss()
                    }
                    .accessibilityIdentifier("jarSaveButton")
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || goalValue <= 0)
                }
            }
        }
        .dismissKeyboardOnTap()
    }
}

struct EntryAddSheet: View {
    let jar: Jar
    let onSave: (Double, Date, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isDeposit = true
    @State private var amountText = ""
    @State private var date = Date()
    @State private var note = ""

    private var signedAmount: Double {
        let value = Double(amountText) ?? 0
        return isDeposit ? value : -value
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Entry") {
                    Picker("Type", selection: $isDeposit) {
                        Text("Add Cash").tag(true)
                        Text("Take Out").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("entryTypePicker")

                    HStack {
                        Text("$")
                            .foregroundStyle(FUTheme.inkFaded)
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("entryAmountField")
                    }

                    DatePicker("Date", selection: $date, displayedComponents: .date)
                        .accessibilityIdentifier("entryDatePicker")

                    TextField("Note (optional)", text: $note)
                        .accessibilityIdentifier("entryNoteField")
                }
            }
            .navigationTitle("Log for \(jar.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(signedAmount, date, note)
                        dismiss()
                    }
                    .accessibilityIdentifier("entrySaveButton")
                    .disabled((Double(amountText) ?? 0) <= 0)
                }
            }
        }
        .dismissKeyboardOnTap()
    }
}
