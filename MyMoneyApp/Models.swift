import SwiftUI

enum BillingCycle: String, Codable, CaseIterable, Identifiable {
    case monthly, yearly
    var id: String { rawValue }
    var label: String { self == .monthly ? "Every month" : "Every year" }
}

/// The two groups of expenses: things you must pay, and things you choose.
enum ExpenseKind: String, CaseIterable, Identifiable {
    case essential, lifestyle
    var id: String { rawValue }
    var name: String { self == .essential ? "Essential" : "Lifestyle" }
    var blurb: String {
        self == .essential ? "Rent, loans, bills and things you must pay"
                           : "Subscriptions, shopping and things you choose"
    }
    var icon: String { self == .essential ? "house.fill" : "sparkles" }
    var colors: [Color] { self == .essential ? [.blue, .cyan] : [.pink, .orange] }
    var color: Color { self == .essential ? .blue : .pink }
}

enum SubCategory: String, Codable, CaseIterable, Identifiable {
    // Essential
    case housing, loan, utilities, insurance, groceries, transport, health, education, essentialOther
    // Lifestyle
    case entertainment, music, shopping, cloud, fitness, news, other

    var id: String { rawValue }

    var name: String {
        switch self {
        case .housing: return "Rent / housing"
        case .loan: return "Loan / EMI"
        case .essentialOther: return "Other essential"
        default: return rawValue.capitalized
        }
    }

    var kind: ExpenseKind {
        switch self {
        case .housing, .loan, .utilities, .insurance, .groceries, .transport, .health, .education, .essentialOther:
            return .essential
        default:
            return .lifestyle
        }
    }

    static func categories(for kind: ExpenseKind) -> [SubCategory] {
        allCases.filter { $0.kind == kind }
    }

    var icon: String {
        switch self {
        case .housing: return "house.fill"
        case .loan: return "banknote.fill"
        case .utilities: return "bolt.fill"
        case .insurance: return "shield.fill"
        case .groceries: return "cart.fill"
        case .transport: return "car.fill"
        case .health: return "cross.case.fill"
        case .education: return "book.fill"
        case .essentialOther: return "ellipsis.circle.fill"
        case .entertainment: return "tv.fill"
        case .music: return "music.note"
        case .shopping: return "bag.fill"
        case .cloud: return "icloud.fill"
        case .fitness: return "figure.run"
        case .news: return "newspaper.fill"
        case .other: return "square.grid.2x2.fill"
        }
    }

    var color: Color {
        switch self {
        case .housing: return .blue
        case .loan: return .red
        case .utilities: return .yellow
        case .insurance: return .indigo
        case .groceries: return .green
        case .transport: return .brown
        case .health: return .mint
        case .education: return .teal
        case .essentialOther: return .gray
        case .entertainment: return .pink
        case .music: return .purple
        case .shopping: return .orange
        case .cloud: return .cyan
        case .fitness: return .green
        case .news: return .teal
        case .other: return .gray
        }
    }
}

struct Subscription: Identifiable, Codable {
    var id = UUID()
    var name: String
    var price: Double
    var cycle: BillingCycle = .monthly
    var card: String = ""
    var category: SubCategory = .other
    var nextPayment: Date = Date()
    var payURL: String = ""
    // Loan details (only used when the category is Loan / EMI)
    var loanBalance: Double? = nil      // what is still owed, as of balanceDate
    var interestRate: Double? = nil     // percent per year
    var balanceDate: Date = Date()
    var loanOriginal: Double? = nil     // optional, for the progress bar
    var escrow: Double? = nil           // taxes and insurance held inside the monthly payment

    init(id: UUID = UUID(), name: String, price: Double, cycle: BillingCycle = .monthly,
         card: String = "", category: SubCategory = .other, nextPayment: Date = Date(),
         payURL: String = "", loanBalance: Double? = nil, interestRate: Double? = nil,
         balanceDate: Date = Date(), loanOriginal: Double? = nil, escrow: Double? = nil) {
        self.id = id; self.name = name; self.price = price; self.cycle = cycle
        self.card = card; self.category = category; self.nextPayment = nextPayment
        self.payURL = payURL
        self.loanBalance = loanBalance; self.interestRate = interestRate
        self.balanceDate = balanceDate; self.loanOriginal = loanOriginal
        self.escrow = escrow
    }

    // Older saved data may lack some fields, so fall back to defaults instead of failing.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decode(String.self, forKey: .name)
        price = try c.decode(Double.self, forKey: .price)
        cycle = try c.decodeIfPresent(BillingCycle.self, forKey: .cycle) ?? .monthly
        card = try c.decodeIfPresent(String.self, forKey: .card) ?? ""
        category = try c.decodeIfPresent(SubCategory.self, forKey: .category) ?? .other
        nextPayment = try c.decodeIfPresent(Date.self, forKey: .nextPayment) ?? Date()
        payURL = try c.decodeIfPresent(String.self, forKey: .payURL) ?? ""
        loanBalance = try c.decodeIfPresent(Double.self, forKey: .loanBalance)
        interestRate = try c.decodeIfPresent(Double.self, forKey: .interestRate)
        balanceDate = try c.decodeIfPresent(Date.self, forKey: .balanceDate) ?? Date()
        loanOriginal = try c.decodeIfPresent(Double.self, forKey: .loanOriginal)
        escrow = try c.decodeIfPresent(Double.self, forKey: .escrow)
    }

    /// Turns what the user typed into a web link. Adds https:// if it is missing. Returns nil if it isn't a web address.
    static func makeLink(_ text: String) -> URL? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        let full = t.contains("://") ? t : "https://" + t
        guard let url = URL(string: full), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host, host.contains(".") else { return nil }
        return url
    }

    var payLink: URL? { Subscription.makeLink(payURL) }

    // MARK: Loan maths (reducing balance: each month add interest, then subtract the EMI)

    /// The part of the monthly payment that goes to the loan itself (principal + interest), without escrow.
    var loanPayment: Double { max(0, price - (escrow ?? 0)) }

    /// How the next payment will be split, based on what is owed now.
    var loanNextSplit: (interest: Double, principal: Double)? {
        guard let bal = loanOutstanding, bal > 0.005 else { return nil }
        let interest = bal * (interestRate ?? 0) / 100 / 12
        return (interest, min(bal, max(0, loanPayment - interest)))
    }

    /// EMI dates that fall after `start` and on or before `end`, counted monthly from the next payment date.
    private func emiDates(after start: Date, upTo end: Date) -> [Date] {
        let cal = Calendar.current
        let s = cal.startOfDay(for: start), e = cal.startOfDay(for: end)
        var n = 0
        while n > -1200, let d = cal.date(byAdding: .month, value: n, to: nextPayment), cal.startOfDay(for: d) > s {
            n -= 1
        }
        var result: [Date] = []
        var k = n
        while k < 1200, let d = cal.date(byAdding: .month, value: k, to: nextPayment) {
            let day = cal.startOfDay(for: d)
            if day > e { break }
            if day > s { result.append(day) }
            k += 1
        }
        return result
    }

    /// What is still owed today, after every EMI that has fallen due since the balance date. Nil if no balance was entered.
    var loanOutstanding: Double? {
        guard category == .loan, let start = loanBalance else { return nil }
        var bal = start
        let r = (interestRate ?? 0) / 100 / 12
        for _ in emiDates(after: balanceDate, upTo: Date()) {
            bal = max(0, bal + bal * r - loanPayment)
            if bal <= 0.005 { return 0 }
        }
        return bal
    }

    /// Number of EMIs still to pay. Nil if the EMI is too small to ever clear the interest.
    var loanMonthsLeft: Int? {
        guard let bal = loanOutstanding, loanPayment > 0 else { return nil }
        if bal <= 0.005 { return 0 }
        let r = (interestRate ?? 0) / 100 / 12
        if r == 0 { return Int(ceil(bal / loanPayment)) }
        let x = 1 - bal * r / loanPayment
        if x <= 0 { return nil }
        return Int(ceil(-log(x) / log(1 + r)))
    }

    var loanPayoffDate: Date? {
        guard let n = loanMonthsLeft, n > 0 else { return nil }
        return Calendar.current.date(byAdding: .month, value: n - 1, to: upcoming)
    }

    /// 0 to 1, only when the original amount was entered.
    var loanProgress: Double? {
        guard let original = loanOriginal, original > 0, let owed = loanOutstanding else { return nil }
        return min(1, max(0, 1 - owed / original))
    }

    var kind: ExpenseKind { category.kind }
    var monthlyCost: Double { cycle == .yearly ? price / 12 : price }
    var yearlyCost: Double { cycle == .yearly ? price : price * 12 }

    /// The next payment date on or after today.
    var upcoming: Date {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let unit: Calendar.Component = cycle == .monthly ? .month : .year
        for n in 0..<600 {
            guard let d = cal.date(byAdding: unit, value: n, to: nextPayment) else { break }
            if d >= today { return d }
        }
        return today
    }

    var daysUntil: Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()),
                                  to: cal.startOfDay(for: upcoming)).day ?? 0
    }
}

struct CardTotal: Identifiable {
    let name: String
    let total: Double
    var id: String { name }
}

struct CategoryTotal: Identifiable {
    let category: SubCategory
    let monthly: Double
    var id: String { category.rawValue }
}

/// Holds the list and saves it to an encrypted-at-rest JSON file in the app's Documents folder.
final class SubscriptionStore: ObservableObject {
    @Published var items: [Subscription] = [] {
        didSet { save() }
    }

    private let fileURL: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("subscriptions.json")

    init() { load() }

    /// Pass nil for everything, a kind for essential or lifestyle only, and optionally one category (for example loans).
    func scoped(_ kind: ExpenseKind?, category: SubCategory? = nil) -> [Subscription] {
        items.filter { item in
            (kind == nil || item.kind == kind) && (category == nil || item.category == category)
        }
    }

    func monthly(_ kind: ExpenseKind?, category: SubCategory? = nil) -> Double {
        scoped(kind, category: category).reduce(0) { $0 + $1.monthlyCost }
    }
    func yearly(_ kind: ExpenseKind?, category: SubCategory? = nil) -> Double {
        scoped(kind, category: category).reduce(0) { $0 + $1.yearlyCost }
    }

    func byCard(_ kind: ExpenseKind?, category: SubCategory? = nil) -> [CardTotal] {
        Dictionary(grouping: scoped(kind, category: category)) { $0.card.isEmpty ? "No card listed" : $0.card }
            .map { CardTotal(name: $0.key, total: $0.value.reduce(0) { $0 + $1.monthlyCost }) }
            .sorted { $0.total > $1.total }
    }

    func byCategory(_ kind: ExpenseKind?, category: SubCategory? = nil) -> [CategoryTotal] {
        Dictionary(grouping: scoped(kind, category: category)) { $0.category }
            .map { CategoryTotal(category: $0.key, monthly: $0.value.reduce(0) { $0 + $1.monthlyCost }) }
            .sorted { $0.monthly > $1.monthly }
    }

    /// Cards and accounts used before, most used first. Matching ignores upper and lower case.
    var savedCards: [String] {
        var found: [String: (name: String, count: Int)] = [:]
        for item in items {
            let t = item.card.trimmingCharacters(in: .whitespaces)
            if t.isEmpty { continue }
            let key = t.lowercased()
            found[key] = (found[key]?.name ?? t, (found[key]?.count ?? 0) + 1)
        }
        return found.values
            .sorted { a, b in
                a.count != b.count ? a.count > b.count
                                   : a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
            .map { $0.name }
    }

    /// If the typed card matches a saved one, reuse the saved spelling so the same card is never split in two.
    func canonicalCard(_ text: String) -> String {
        let t = text.trimmingCharacters(in: .whitespaces)
        return savedCards.first { $0.caseInsensitiveCompare(t) == .orderedSame } ?? t
    }

    var loans: [Subscription] { items.filter { $0.category == .loan } }

    /// Total still owed across loans that have a balance. Nil if none do.
    var loanOwed: Double? {
        let balances = loans.compactMap { $0.loanOutstanding }
        return balances.isEmpty ? nil : balances.reduce(0, +)
    }

    var byRenewal: [Subscription] { items.sorted { $0.upcoming < $1.upcoming } }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Subscription].self, from: data) else { return }
        items = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        #if os(iOS)
        let options: Data.WritingOptions = [.atomic, .completeFileProtection]
        #else
        let options: Data.WritingOptions = [.atomic]
        #endif
        try? data.write(to: fileURL, options: options)
    }
}

func money(_ value: Double) -> String {
    value.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
}
