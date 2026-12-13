import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            OverviewView()
                .tabItem { Label("Overview", systemImage: "chart.pie.fill") }
            SubscriptionsView()
                .tabItem { Label("Subscriptions", systemImage: "list.bullet.rectangle.fill") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}

// MARK: - Shared styling

struct Backdrop: View {
    var body: some View {
        LinearGradient(colors: [Color.indigo.opacity(0.20), Color.teal.opacity(0.12), Color.pink.opacity(0.08)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }
}

extension View {
    func cardStyle() -> some View {
        self.padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background, in: RoundedRectangle(cornerRadius: 20))
    }
}

struct IconBadge: View {
    let category: SubCategory
    var body: some View {
        Image(systemName: category.icon)
            .foregroundStyle(.white)
            .frame(width: 36, height: 36)
            .background(category.color.gradient, in: RoundedRectangle(cornerRadius: 10))
    }
}

struct BarRow: View {
    let color: Color
    let title: String
    let value: Double
    let total: Double
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(money(value)).fontWeight(.semibold)
            }
            .font(.subheadline)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.18))
                    Capsule().fill(color)
                        .frame(width: g.size.width * CGFloat(total > 0 ? value / total : 0))
                }
            }
            .frame(height: 8)
        }
    }
}

struct DonutChart: View {
    let slices: [(Color, Double)]
    var body: some View {
        let total = max(slices.reduce(0.0) { $0 + $1.1 }, 0.0001)
        ZStack {
            ForEach(0..<slices.count, id: \.self) { i in
                let start = slices[..<i].reduce(0.0) { $0 + $1.1 } / total
                let end = start + slices[i].1 / total
                Circle()
                    .trim(from: start, to: max(start, end - 0.004))
                    .stroke(slices[i].0, style: StrokeStyle(lineWidth: 26))
                    .rotationEffect(.degrees(-90))
            }
        }
        .padding(13)
    }
}

// MARK: - Overview

struct OverviewView: View {
    @EnvironmentObject var store: SubscriptionStore
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        NavigationLink { BreakdownView(period: .monthly) } label: {
                            TotalCard(title: "Monthly", subtitle: "per month", amount: store.monthlyTotal,
                                      colors: [.indigo, .purple], icon: "calendar")
                        }
                        NavigationLink { BreakdownView(period: .yearly) } label: {
                            TotalCard(title: "Yearly", subtitle: "per year", amount: store.yearlyTotal,
                                      colors: [.teal, .green], icon: "calendar.badge.clock")
                        }
                    }
                    .buttonStyle(.plain)

                    CategoryCard()
                    UpcomingCard()
                }
                .padding()
            }
            .background(Backdrop())
            .navigationTitle("My Money")
            .toolbar {
                Button { showingAdd = true } label: { Image(systemName: "plus.circle.fill") }
                    .accessibilityLabel("Add subscription")
            }
            .sheet(isPresented: $showingAdd) { EditView(subscription: nil) }
        }
    }
}

struct TotalCard: View {
    let title: String
    let subtitle: String
    let amount: Double
    let colors: [Color]
    let icon: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                Text(title).fontWeight(.semibold)
                Spacer()
                Image(systemName: "chevron.right").font(.caption)
            }
            Text(money(amount))
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(subtitle).font(.caption).opacity(0.85)
        }
        .foregroundStyle(.white)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 20))
    }
}

struct CategoryCard: View {
    @EnvironmentObject var store: SubscriptionStore
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where your money goes").font(.headline)
            if store.items.isEmpty {
                Text("Add a subscription to see your spending chart.").foregroundStyle(.secondary)
            } else {
                HStack(spacing: 16) {
                    ZStack {
                        DonutChart(slices: store.byCategory.map { ($0.category.color, $0.monthly) })
                        VStack {
                            Text(money(store.monthlyTotal)).font(.headline).minimumScaleFactor(0.6).lineLimit(1)
                            Text("per month").font(.caption2).foregroundStyle(.secondary)
                        }
                        .padding(28)
                    }
                    .frame(width: 140, height: 140)
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(store.byCategory) { c in
                            HStack {
                                Circle().fill(c.category.color).frame(width: 10, height: 10)
                                Text(c.category.name).font(.subheadline)
                                Spacer()
                                Text(money(c.monthly)).font(.subheadline).fontWeight(.semibold)
                            }
                        }
                    }
                }
            }
        }
        .cardStyle()
    }
}

struct UpcomingCard: View {
    @EnvironmentObject var store: SubscriptionStore

    private func whenText(_ s: Subscription) -> String {
        let date = s.upcoming.formatted(.dateTime.month(.abbreviated).day())
        switch s.daysUntil {
        case 0: return "Today · \(date)"
        case 1: return "Tomorrow · \(date)"
        default: return "In \(s.daysUntil) days · \(date)"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Coming up").font(.headline)
            let next = Array(store.byRenewal.prefix(5))
            if next.isEmpty {
                Text("Your next payments will show here.").foregroundStyle(.secondary)
            }
            ForEach(next) { s in
                HStack(spacing: 12) {
                    IconBadge(category: s.category)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.name)
                        Text(whenText(s)).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(money(s.price)).fontWeight(.semibold)
                }
            }
        }
        .cardStyle()
    }
}

// MARK: - Monthly / yearly breakdown page

enum Period { case monthly, yearly }

struct BreakdownView: View {
    @EnvironmentObject var store: SubscriptionStore
    let period: Period

    private var isMonthly: Bool { period == .monthly }
    private var total: Double { isMonthly ? store.monthlyTotal : store.yearlyTotal }
    private func amount(_ s: Subscription) -> Double { isMonthly ? s.monthlyCost : s.yearlyCost }
    private var scale: Double { isMonthly ? 1 : 12 }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(money(total)).font(.system(size: 44, weight: .bold, design: .rounded))
                    Text(isMonthly ? "you pay every month" : "you pay every year").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(LinearGradient(colors: isMonthly ? [.indigo.opacity(0.25), .purple.opacity(0.25)]
                                                             : [.teal.opacity(0.25), .green.opacity(0.25)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 20))

                VStack(alignment: .leading, spacing: 12) {
                    Text("By category").font(.headline)
                    ForEach(store.byCategory) { c in
                        BarRow(color: c.category.color, title: c.category.name, value: c.monthly * scale, total: total)
                    }
                }
                .cardStyle()

                VStack(alignment: .leading, spacing: 12) {
                    Text("By card").font(.headline)
                    ForEach(store.byCard) { c in
                        BarRow(color: .indigo, title: c.name, value: c.total * scale, total: total)
                    }
                }
                .cardStyle()

                VStack(alignment: .leading, spacing: 12) {
                    Text(isMonthly ? "What you pay each month" : "What you pay each year").font(.headline)
                    ForEach(store.items.sorted { amount($0) > amount($1) }) { s in
                        HStack(spacing: 12) {
                            IconBadge(category: s.category)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.name)
                                Text(s.cycle == .yearly ? "Billed yearly" : "Billed monthly")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(money(amount(s))).fontWeight(.semibold)
                        }
                    }
                }
                .cardStyle()
            }
            .padding()
        }
        .background(Backdrop())
        .navigationTitle(isMonthly ? "Monthly expenses" : "Yearly expenses")
    }
}

// MARK: - Subscriptions list

struct SubscriptionsView: View {
    @EnvironmentObject var store: SubscriptionStore
    @State private var showingAdd = false
    @State private var editing: Subscription?

    private func detail(_ s: Subscription) -> String {
        var parts = [s.cycle == .yearly ? "\(money(s.price)) per year" : "Monthly"]
        parts.append("Next " + s.upcoming.formatted(.dateTime.month(.abbreviated).day()))
        if !s.card.isEmpty { parts.append(s.card) }
        return parts.joined(separator: "  ·  ")
    }

    var body: some View {
        NavigationStack {
            List {
                if store.items.isEmpty {
                    Text("Nothing here yet. Tap + to add your first subscription.")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.byRenewal) { s in
                    Button { editing = s } label: {
                        HStack(spacing: 12) {
                            IconBadge(category: s.category)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.name).fontWeight(.medium)
                                Text(detail(s)).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(money(s.monthlyCost)).fontWeight(.semibold)
                                Text("per month").font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { offsets in
                    let ids = offsets.map { store.byRenewal[$0].id }
                    store.items.removeAll { ids.contains($0.id) }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Backdrop())
            .navigationTitle("Subscriptions")
            .toolbar {
                Button { showingAdd = true } label: { Image(systemName: "plus.circle.fill") }
                    .accessibilityLabel("Add subscription")
            }
            .sheet(isPresented: $showingAdd) { EditView(subscription: nil) }
            .sheet(item: $editing) { EditView(subscription: $0) }
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("lockOn") private var lockOn = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Remind me on the 1st", isOn: $reminderOn)
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("Sends a notification on the 1st of every month at 9:00 AM.")
                }
                Section {
                    Toggle("Lock with Face ID or passcode", isOn: $lockOn)
                } header: {
                    Text("Security")
                } footer: {
                    Text("Your data stays on this device and is never sent anywhere.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Backdrop())
            .navigationTitle("Settings")
            .onChange(of: reminderOn) { on in
                on ? Reminder.enable() : Reminder.disable()
            }
        }
    }
}
