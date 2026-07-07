import Foundation

@MainActor
final class Store: ObservableObject {
    @Published private(set) var jars: [Jar] = []

    static let freeJarLimit = 1
    static let freeHistoryLimit = 20

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("fillup_jars.json")
        if ProcessInfo.processInfo.arguments.contains("-uiTestReset") {
            try? FileManager.default.removeItem(at: fileURL)
        }
        load()
        if jars.isEmpty {
            seedDefaults()
        }
    }

    private func seedDefaults() {
        let now = Date()
        let entries = [
            JarEntry(amount: 20, date: Calendar.current.date(byAdding: .day, value: -14, to: now)!, note: "Started saving"),
            JarEntry(amount: 15, date: Calendar.current.date(byAdding: .day, value: -7, to: now)!, note: "Birthday cash"),
            JarEntry(amount: -5, date: Calendar.current.date(byAdding: .day, value: -3, to: now)!, note: "Snack money"),
            JarEntry(amount: 10, date: now, note: "")
        ]
        jars = [Jar(name: "My Jar", style: .coinJar, goalAmount: 100, entries: entries)]
        save()
    }

    // MARK: - Jar management

    func canAddJar(isPro: Bool) -> Bool {
        isPro || jars.count < Self.freeJarLimit
    }

    @discardableResult
    func addJar(name: String, style: JarStyle, goalAmount: Double, isPro: Bool) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, canAddJar(isPro: isPro) else { return false }
        jars.append(Jar(name: trimmed, style: style, goalAmount: max(1, goalAmount)))
        save()
        return true
    }

    func updateJar(_ id: UUID, name: String, style: JarStyle, goalAmount: Double) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = jars.firstIndex(where: { $0.id == id }) else { return }
        jars[idx].name = trimmed
        jars[idx].style = style
        jars[idx].goalAmount = max(1, goalAmount)
        save()
    }

    func deleteJar(_ id: UUID) {
        jars.removeAll { $0.id == id }
        save()
    }

    // MARK: - Entry management

    func canAddEntry(to jarID: UUID, isPro: Bool) -> Bool {
        guard let jar = jars.first(where: { $0.id == jarID }) else { return false }
        return isPro || jar.entries.count < Self.freeHistoryLimit
    }

    @discardableResult
    func addEntry(to jarID: UUID, amount: Double, date: Date, note: String, isPro: Bool) -> Bool {
        guard let idx = jars.firstIndex(where: { $0.id == jarID }), amount != 0 else { return false }
        guard canAddEntry(to: jarID, isPro: isPro) else { return false }
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        jars[idx].entries.append(JarEntry(amount: amount, date: date, note: trimmedNote))
        jars[idx].entries.sort { $0.date > $1.date }
        save()
        return true
    }

    func deleteEntry(_ entryID: UUID, from jarID: UUID) {
        guard let idx = jars.firstIndex(where: { $0.id == jarID }) else { return }
        jars[idx].entries.removeAll { $0.id == entryID }
        save()
    }

    func deleteAllData() {
        jars = []
        seedDefaults()
    }

    // MARK: - Persistence

    private struct Snapshot: Codable {
        var jars: [Jar]
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let decoded = try? JSONDecoder().decode(Snapshot.self, from: data) {
            jars = decoded.jars
        }
    }

    private func save() {
        let snapshot = Snapshot(jars: jars)
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
