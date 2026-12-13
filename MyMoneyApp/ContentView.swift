import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: SubscriptionStore
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("lockOn") private var lockOn = true
    @State private var showingAdd = false
    @State private var editing: Subscription?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(money(store.monthlyTotal))
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                        Text("per month  ·  \(money(store.yearlyTotal)) per year")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }

                Section("Subscriptions") {
                    if store.items.isEmpty {
                        Text("Nothing here yet. Tap + to add your first subscription.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(store.items) { item in
                        Button { editing = item } label: { row(item) }
                            .buttonStyle(.plain)
                    }
                    .onDelete { store.items.remove(atOffsets: $0) }
                }

                if !store.byCard.isEmpty {
                    Section("Monthly cost by card") {
                        ForEach(store.byCard) { c in
                            HStack {
                                Text(c.name)
                                Spacer()
                                Text(money(c.total)).fontWeight(.semibold)
                            }
                        }
                    }
                }

                Section {
                    Toggle("Remind me on the 1st", isOn: $reminderOn)
                    Toggle("Lock with Face ID or passcode", isOn: $lockOn)
                } header: {
                    Text("Settings")
                } footer: {
                    Text("The reminder is sent on the 1st of every month at 9:00 AM. Your data stays on this device.")
                }
            }
            .navigationTitle("My Money")
            .toolbar {
                Button { showingAdd = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Add subscription")
            }
            .sheet(isPresented: $showingAdd) { EditView(subscription: nil) }
            .sheet(item: $editing) { EditView(subscription: $0) }
            .onChange(of: reminderOn) { on in
                on ? Reminder.enable() : Reminder.disable()
            }
        }
    }

    private func row(_ item: Subscription) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                Text(detail(item)).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(money(item.monthlyCost)).fontWeight(.semibold)
                Text("per month").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
    }

    private func detail(_ item: Subscription) -> String {
        var parts = [item.cycle == .yearly ? "\(money(item.price)) per year" : "Monthly"]
        if !item.card.isEmpty { parts.append(item.card) }
        return parts.joined(separator: "  ·  ")
    }
}
