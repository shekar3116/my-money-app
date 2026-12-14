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
    @State private var loanBalanceText = ""
    @State private var rateText = ""
    @State private var originalText = ""
    @State private var escrowText = ""
    @State private var balanceDate = Date()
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

    private func num(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }
    private var loanFieldsBad: Bool {
        guard category == .loan else { return false }
        let notNumbers = [loanBalanceText, rateText, originalText, escrowText].contains {
            !$0.trimmingCharacters(in: .whitespaces).isEmpty && num($0) == nil
        }
        let balanceWithoutRate = !loanBalanceText.trimmingCharacters(in: .whitespaces).isEmpty
            && rateText.trimmingCharacters(in: .whitespaces).isEmpty
        return notNumbers || balanceWithoutRate || escrowTooBig
    }
    private var escrowTooBig: Bool {
        guard category == .loan, let e = num(escrowText), let p = price else { return false }
        return e >= p
    }

    private var linkIsBad: Bool {
        !payURL.trimmingCharacters(in: .whitespaces).isEmpty && Subscription.makeLink(payURL) == nil
    }
    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && price != nil && !linkIsBad && !loanFieldsBad
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                TextField(category == .loan ? "Total monthly payment" : "Price", text: $priceText).decimalKeyboard()
                if category != .loan {
                    Picker("Billed", selection: $cycle) {
                        ForEach(BillingCycle.allCases) { Text($0.label).tag($0) }
                    }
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
                if category == .loan {
                    Section {
                        TextField("Amount you still owe", text: $loanBalanceText).decimalKeyboard()
                        DatePicker("Balance as of", selection: $balanceDate, displayedComponents: .date)
                        TextField("Interest rate (% per year)", text: $rateText).decimalKeyboard()
                        TextField("Escrow inside the payment (optional)", text: $escrowText).decimalKeyboard()
                        TextField("Original loan amount (optional)", text: $originalText).decimalKeyboard()
                    } header: {
                        Text("Loan details")
                    } footer: {
                        if escrowTooBig {
                            Text("Escrow has to be less than the total monthly payment.").foregroundStyle(.red)
                        } else {
                            Text("Enter the unpaid principal from your statement and its date. The interest rate is needed with it. Escrow (taxes and insurance) is part of your payment but does not reduce the loan, so the app takes it out before working out principal and interest. After each payment date it updates what you owe.")
                        }
                    }
                }
                DatePicker(category == .loan ? "Next EMI date" : "Next payment", selection: $nextPayment, displayedComponents: .date)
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
                loanBalanceText = s.loanBalance.map { String($0) } ?? ""
                rateText = s.interestRate.map { String($0) } ?? ""
                originalText = s.loanOriginal.map { String($0) } ?? ""
                escrowText = s.escrow.map { String($0) } ?? ""
                balanceDate = s.balanceDate
            }
        }
        .sheetSize()
    }

    private func save() {
        guard let price else { return }
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        let cleanCard = store.canonicalCard(card)
        let cleanURL = payURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let isLoan = category == .loan
        let finalCycle = isLoan ? BillingCycle.monthly : cycle
        let balance = isLoan ? num(loanBalanceText) : nil
        let rate = isLoan ? num(rateText) : nil
        let original = isLoan ? num(originalText) : nil
        let escrowValue = isLoan ? num(escrowText) : nil
        if let s = subscription, let i = store.items.firstIndex(where: { $0.id == s.id }) {
            store.items[i].name = cleanName
            store.items[i].price = price
            store.items[i].cycle = finalCycle
            store.items[i].card = cleanCard
            store.items[i].category = category
            store.items[i].nextPayment = nextPayment
            store.items[i].payURL = cleanURL
            store.items[i].loanBalance = balance
            store.items[i].interestRate = rate
            store.items[i].balanceDate = balanceDate
            store.items[i].loanOriginal = original
            store.items[i].escrow = escrowValue
        } else {
            store.items.append(Subscription(name: cleanName, price: price, cycle: finalCycle,
                                            card: cleanCard, category: category, nextPayment: nextPayment,
                                            payURL: cleanURL, loanBalance: balance, interestRate: rate,
                                            balanceDate: balanceDate, loanOriginal: original, escrow: escrowValue))
        }
        dismiss()
    }
}
