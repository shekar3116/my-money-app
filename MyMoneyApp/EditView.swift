import SwiftUI

struct EditView: View {
    @EnvironmentObject var store: SubscriptionStore
    @Environment(\.dismiss) private var dismiss

    let subscription: Subscription?

    @State private var name = ""
    @State private var priceText = ""
    @State private var cycle: BillingCycle = .monthly
    @State private var card = ""
    @State private var kind: ExpenseKind = .lifestyle
    @State private var category: SubCategory = .entertainment
    @State private var nextPayment = Date()
    @State private var payURL = ""
    @State private var confirmDelete = false

    private var price: Double? {
        Double(priceText.replacingOccurrences(of: ",", with: "."))
    }
    /// Saved cards that contain what is being typed, so one tap fills it in.
    private var matches: [String] {
        let typed = card.trimmingCharacters(in: .whitespaces)
        if typed.isEmpty { return [] }
        return store.savedCards.filter {
            $0.localizedCaseInsensitiveContains(typed) && $0.caseInsensitiveCompare(typed) != .orderedSame
        }
    }

    private var linkIsBad: Bool {
        !payURL.trimmingCharacters(in: .whitespaces).isEmpty && Subscription.makeLink(payURL) == nil
    }
    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && price != nil && !linkIsBad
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
                    Picker("Type", selection: $kind) {
                        ForEach(ExpenseKind.allCases) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Category", selection: $category) {
                        ForEach(SubCategory.categories(for: kind)) { c in
                            Label(c.name, systemImage: c.icon).tag(c)
                        }
                    }
                } footer: {
                    Text(kind.blurb)
                }
                DatePicker("Next payment", selection: $nextPayment, displayedComponents: .date)
                Section {
                    TextField("Payment link (optional)", text: $payURL)
                        .textContentType(.URL)
                        .autocorrectionDisabled()
                } footer: {
                    if linkIsBad {
                        Text("That doesn't look like a web address. Example: netflix.com/account")
                            .foregroundStyle(.red)
                    } else {
                        Text("Where you pay this expense. A Pay button will appear on the list.")
                    }
                }
                Section {
                    TextField("Card or account", text: $card)
                    if !store.savedCards.isEmpty {
                        Menu("Choose a saved card or account") {
                            ForEach(store.savedCards, id: \.self) { c in
                                Button(c) { card = c }
                            }
                        }
                    }
                    ForEach(matches, id: \.self) { c in
                        Button("Use \(c)") { card = c }
                            .buttonStyle(.borderless)
                    }
                } header: {
                    Text("Payment method")
                } footer: {
                    Text("Use a nickname or the last 4 digits only. Never enter a full card number.")
                }
                if subscription != nil {
                    Section {
                        Button("Delete expense", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .formStyle(.grouped)
            .confirmationDialog("Delete this expense?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if let s = subscription { store.items.removeAll { $0.id == s.id } }
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
            .navigationTitle(subscription == nil ? "New expense" : "Edit expense")
            .inlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(!isValid)
                }
            }
            .onChange(of: kind) { newKind in
                if category.kind != newKind {
                    category = SubCategory.categories(for: newKind).first ?? .other
                }
            }
            .onAppear {
                guard let s = subscription else { return }
                name = s.name
                priceText = String(s.price)
                cycle = s.cycle
                card = s.card
                category = s.category
                kind = s.category.kind
                nextPayment = s.nextPayment
                payURL = s.payURL
            }
        }
        .sheetSize()
    }

    private func save() {
        guard let price else { return }
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        let cleanCard = store.canonicalCard(card)
        let cleanURL = payURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if let s = subscription, let i = store.items.firstIndex(where: { $0.id == s.id }) {
            store.items[i].name = cleanName
            store.items[i].price = price
            store.items[i].cycle = cycle
            store.items[i].card = cleanCard
            store.items[i].category = category
            store.items[i].nextPayment = nextPayment
            store.items[i].payURL = cleanURL
        } else {
            store.items.append(Subscription(name: cleanName, price: price, cycle: cycle,
                                            card: cleanCard, category: category, nextPayment: nextPayment,
                                            payURL: cleanURL))
        }
        dismiss()
    }
}
