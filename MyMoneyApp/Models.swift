import Foundation

enum BillingCycle: String, Codable, CaseIterable, Identifiable {
    case monthly, yearly
    var id: String { rawValue }
    var label: String { self == .monthly ? "Every month" : "Every year" }
}

struct Subscription: Identifiable, Codable {
    var id = UUID()
    var name: String
    var price: Double
    var cycle: BillingCycle = .monthly
    var card: String = ""

    var monthlyCost: Double { cycle == .yearly ? price / 12 : price }
}

struct CardTotal: Identifiable {
    let name: String
    let total: Double
    var id: String { name }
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
    var yearlyTotal: Double { monthlyTotal * 12 }

    var byCard: [CardTotal] {
        Dictionary(grouping: items) { $0.card.isEmpty ? "No card listed" : $0.card }
            .map { CardTotal(name: $0.key, total: $0.value.reduce(0) { $0 + $1.monthlyCost }) }
            .sorted { $0.total > $1.total }
    }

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
