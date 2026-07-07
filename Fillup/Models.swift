import Foundation

enum JarStyle: String, Codable, CaseIterable, Identifiable {
    case coinJar = "Coin Jar"
    case allowance = "Allowance Jar"
    case vacation = "Vacation Jar"
    case emergency = "Emergency Jar"
    case custom = "Custom"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .coinJar: return "banknote.fill"
        case .allowance: return "figure.child"
        case .vacation: return "airplane"
        case .emergency: return "cross.case.fill"
        case .custom: return "shippingbox.fill"
        }
    }
}

struct JarEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var amount: Double          // positive = deposit, negative = withdrawal
    var date: Date
    var note: String

    init(id: UUID = UUID(), amount: Double, date: Date = Date(), note: String = "") {
        self.id = id
        self.amount = amount
        self.date = date
        self.note = note
    }

    var isDeposit: Bool { amount >= 0 }
}

struct Jar: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var style: JarStyle
    var goalAmount: Double
    var entries: [JarEntry]
    var createdDate: Date

    init(
        id: UUID = UUID(),
        name: String,
        style: JarStyle = .coinJar,
        goalAmount: Double = 100,
        entries: [JarEntry] = [],
        createdDate: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.style = style
        self.goalAmount = max(1, goalAmount)
        self.entries = entries
        self.createdDate = createdDate
    }

    var balance: Double {
        entries.reduce(0) { $0 + $1.amount }
    }

    /// 0 = empty jar, 1 = goal reached or exceeded.
    var progress: Double {
        guard goalAmount > 0 else { return 0 }
        return min(1, max(0, balance / goalAmount))
    }

    var isFull: Bool {
        balance >= goalAmount
    }

    var remaining: Double {
        max(0, goalAmount - balance)
    }

    /// Average deposit amount per day over the jar's real saving history,
    /// used to project "days until full at current pace" (Pro bonus feature).
    var averageDailyPace: Double {
        let deposits = entries.filter { $0.amount > 0 }
        guard let firstDate = deposits.map(\.date).min() else { return 0 }
        let days = max(1, Date().timeIntervalSince(firstDate) / 86400.0)
        let totalDeposited = deposits.reduce(0) { $0 + $1.amount }
        return totalDeposited / days
    }

    /// Projected whole days remaining until the jar reaches its goal at the
    /// current average daily saving pace. Returns nil if already full or if
    /// there isn't enough history to estimate a pace.
    var projectedDaysUntilFull: Int? {
        guard !isFull else { return nil }
        let pace = averageDailyPace
        guard pace > 0.01 else { return nil }
        return Int((remaining / pace).rounded(.up))
    }
}
