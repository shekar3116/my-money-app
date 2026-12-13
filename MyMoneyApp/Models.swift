import SwiftUI

enum BillingCycle: String, Codable, CaseIterable, Identifiable {
    case monthly, yearly
    var id: String { rawValue }
    var label: String { self == .monthly ? "Every month" : "Every year" }
}

enum SubCategory: String, Codable, CaseIterable, Identifiable {
    case entertainment, music, shopping, cloud, fitness, news, utilities, other
    var id: String { rawValue }
    var name: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .entertainment: "tv.fill"
        case .music: "music.note"
        case .shopping: "bag.fill"
        case .cloud: "icloud.fill"
        case .fitness: "figure.run"
        case .news: "newspaper.fill"
        case .utilities: "bolt.fill"
        case .other: "square.grid.2x2.fill"
        }
    }
    var color: Color {
        switch self {
        case .entertainment: .pink
        case .music: .purple
        case .shopping: .orange
        case .cloud: .blue
        case .fitness: .green
        case .news: .teal
        case .utilities: .yellow
        case .other: .gray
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

    init(id: UUID = UUID(), name: String, price: Double, cycle: BillingCycle = .monthly,
         card: String = "", category: SubCategory = .other, nextPayment: Date = Date()) {
        self.id = id; self.name = name; self.price = price; self.cycle = cycle
        self.card = card; self.category = category; self.nextPayment = nextPayment
    }

    // Older saved data has no category or date, so fall back to defaults instead of failing.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decode(String.self, forKey: .name)
        price = try c.decode(Double.self, forKey: .price)
        cycle = try c.decodeIfPresent(BillingCycle.self, forKey: .cycle) ?? .monthly
        card = try c.decodeIfPresent(String.self, forKey: .card) ?? ""
        category = try c.decodeIfPresent(SubCategory.self, forKey: .category) ?? .other
        nextPayment = try c.decodeIfPresent(Date.self, forKey: .nextPayment) ?? Date()
    }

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

    var monthlyTotal: Double { items.reduce(0) { $0 + $1.monthlyCost } }
    var yearlyTotal: Double { items.reduce(0) { $0 + $1.yearlyCost } }

    var byCard: [CardTotal] {
        Dictionary(grouping: items) { $0.card.isEmpty ? "No card listed" : $0.card }
            .map { CardTotal(name: $0.key, total: $0.value.reduce(0) { $0 + $1.monthlyCost }) }
            .sorted { $0.total > $1.total }
    }

    var byCategory: [CategoryTotal] {
        Dictionary(grouping: items) { $0.category }
            .map { CategoryTotal(category: $0.key, monthly: $0.value.reduce(0) { $0 + $1.monthlyCost }) }
            .sorted { $0.monthly > $1.monthly }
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
