import SwiftUI

struct EditView: View {
    @EnvironmentObject var store: SubscriptionStore
    @Environment(\.dismiss) private var dismiss

    let subscription: Subscription?

    @State private var name = ""
    @State private var priceText = ""
    @State private var cycle: BillingCycle = .monthly
    @State private var card = ""

    private var price: Double? {
        Double(priceText.replacingOccurrences(of: ",", with: "."))
    }
    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && price != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                TextField("Price", text: $priceText).decimalKeyboard()
                Picker("Billed", selection: $cycle) {
                    ForEach(BillingCycle.allCases) { Text($0.label).tag($0) }
                }
                Section {
                    TextField("Card or account", text: $card)
                } footer: {
                    Text("Use a nickname or the last 4 digits only. Never enter a full card number.")
                }
            }
            .navigationTitle(subscription == nil ? "New subscription" : "Edit subscription")
            .inlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(!isValid)
                }
            }
            .onAppear {
                guard let s = subscription else { return }
                name = s.name
                priceText = String(s.price)
                cycle = s.cycle
                card = s.card
            }
        }
        .sheetSize()
    }

    private func save() {
        guard let price else { return }
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        let cleanCard = card.trimmingCharacters(in: .whitespaces)
        if let s = subscription, let i = store.items.firstIndex(where: { $0.id == s.id }) {
            store.items[i].name = cleanName
            store.items[i].price = price
            store.items[i].cycle = cycle
            store.items[i].card = cleanCard
        } else {
            store.items.append(Subscription(name: cleanName, price: price, cycle: cycle, card: cleanCard))
        }
        dismiss()
    }
}
