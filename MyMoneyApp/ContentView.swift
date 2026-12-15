import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    var body: some View {
        TabView {
            OverviewView()
                .tabItem { Label("Overview", systemImage: "chart.pie.fill") }
            ExpensesView()
                .tabItem { Label("Expenses", systemImage: "list.bullet.rectangle.fill") }
            CalendarView()
                .tabItem { Label("Calendar", systemImage: "calendar") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .tint(Theme.gold)
        .preferredColorScheme(.dark)
        .onAppear {
            if UserDefaults.standard.bool(forKey: "reminderOn") { Reminder.schedule() }
        }
    }
}

// MARK: - Midnight Gold theme

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

enum Theme {
    static let bgTop = Color(hex: 0x0B1226)
    static let bgBottom = Color(hex: 0x05070F)
    static let card = Color(hex: 0x131B33)
    static let gold = Color(hex: 0xE3C27A)
    static let goldDeep = Color(hex: 0xB8924A)
    static let cream = Color(hex: 0xF4EBD6)
    static let goldGradient = LinearGradient(colors: [Color(hex: 0xF6E3B0), Color(hex: 0xE3C27A), Color(hex: 0xB8924A)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing)
    static let border = LinearGradient(colors: [gold.opacity(0.55), gold.opacity(0.10)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
}

// MARK: - Shared styling

struct Backdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgTop, Theme.bgBottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Theme.gold.opacity(0.18), .clear], center: .topTrailing,
                           startRadius: 10, endRadius: 420)
        }
        .ignoresSafeArea()
    }
}

extension View {
    func cardStyle() -> some View {
        self.padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.border, lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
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
    @AppStorage("overviewPeriod") private var periodRaw = Period.monthly.rawValue
    @State private var showingAdd = false

    private var period: Period { Period(rawValue: periodRaw) ?? .monthly }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Show amounts", selection: $periodRaw) {
                        ForEach(Period.allCases) { Text($0.label).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)

                    NavigationLink { BreakdownView(initial: period, kind: nil) } label: {
                        TotalHero(period: period)
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 12) {
                        ForEach(ExpenseKind.allCases) { kind in
                            NavigationLink { BreakdownView(initial: period, kind: kind) } label: {
                                KindCard(kind: kind, period: period)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    NavigationLink { BreakdownView(initial: period, kind: nil, category: .loan) } label: {
                        LoanCard(period: period)
                    }
                    .buttonStyle(.plain)

                    CategoryCard(period: period)
                    UpcomingCard()
                }
                .padding()
            }
            .background(Backdrop())
            .navigationTitle("My Money")
            .toolbar {
                Button { showingAdd = true } label: { Image(systemName: "plus.circle.fill") }
                    .accessibilityLabel("Add expense")
            }
            .sheet(isPresented: $showingAdd) { EditView(subscription: nil) }
        }
    }
}

/// The big total for the selected period.
struct TotalHero: View {
    @EnvironmentObject var store: SubscriptionStore
    let period: Period
    private var main: Double { period == .monthly ? store.monthly(nil) : store.yearly(nil) }
    private var other: String {
        period == .monthly ? "\(money(store.yearly(nil))) every year" : "\(money(store.monthly(nil))) every month"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(period == .monthly ? "Every month" : "Every year", systemImage: "calendar").fontWeight(.semibold)
                Spacer()
                Image(systemName: "chevron.right").font(.caption)
            }
            Text(money(main))
                .font(.system(size: 46, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.goldGradient)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(other).font(.headline).foregroundStyle(Theme.cream.opacity(0.85))
        }
        .foregroundStyle(Theme.gold)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(Theme.border, lineWidth: 1.2))
        .shadow(color: Theme.gold.opacity(0.18), radius: 24, y: 10)
    }
}

/// Essential or Lifestyle summary for the selected period.
struct KindCard: View {
    @EnvironmentObject var store: SubscriptionStore
    let kind: ExpenseKind
    let period: Period
    private var main: Double { period == .monthly ? store.monthly(kind) : store.yearly(kind) }
    private var other: String {
        period == .monthly ? "\(money(store.yearly(kind))) per year" : "\(money(store.monthly(kind))) per month"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: kind.icon)
                Text(kind.name).fontWeight(.semibold)
                Spacer()
                Image(systemName: "chevron.right").font(.caption)
            }
            Text(money(main))
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.cream)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(period == .monthly ? "per month" : "per year").font(.caption).foregroundStyle(Theme.cream.opacity(0.65))
            Text(other).font(.caption).foregroundStyle(Theme.cream.opacity(0.65))
        }
        .foregroundStyle(Theme.gold)
        .cardStyle()
        .overlay(alignment: .topTrailing) {
            Circle().fill(kind.color).frame(width: 8, height: 8).padding(14)
        }
    }
}

/// Loans and EMIs, with the selected period shown first.
struct LoanCard: View {
    @EnvironmentObject var store: SubscriptionStore
    let period: Period
    private var count: Int { store.scoped(nil, category: .loan).count }
    private var main: Double {
        period == .monthly ? store.monthly(nil, category: .loan) : store.yearly(nil, category: .loan)
    }
    private var other: String {
        period == .monthly ? "\(money(store.yearly(nil, category: .loan))) per year"
                           : "\(money(store.monthly(nil, category: .loan))) per month"
    }
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: SubCategory.loan.icon)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(Theme.gold.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text("Loans").fontWeight(.semibold)
                Text(count == 0 ? "No loans added yet" : (count == 1 ? "1 loan" : "\(count) loans"))
                    .font(.caption).opacity(0.85)
                if let owed = store.loanOwed {
                    Text("Still owed \(money(owed))").font(.caption).fontWeight(.semibold)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(money(main))
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .foregroundStyle(Theme.cream)
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text(period == .monthly ? "per month" : "per year").font(.caption).foregroundStyle(Theme.cream.opacity(0.65))
                Text(other).font(.caption).foregroundStyle(Theme.cream.opacity(0.65))
            }
            Image(systemName: "chevron.right").font(.caption)
        }
        .foregroundStyle(Theme.gold)
        .cardStyle()
    }
}

struct CategoryCard: View {
    @EnvironmentObject var store: SubscriptionStore
    let period: Period
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Where your money goes").font(.system(.title3, design: .serif)).foregroundStyle(Theme.gold)
            if store.items.isEmpty {
                Text("Add an expense to see your spending chart.").foregroundStyle(.secondary)
            } else {
                HStack(spacing: 16) {
                    ZStack {
                        DonutChart(slices: store.byCategory(nil).map { ($0.category.color, $0.monthly) })
                        VStack {
                            Text(money(period == .monthly ? store.monthly(nil) : store.yearly(nil))).font(.headline).minimumScaleFactor(0.6).lineLimit(1)
                            Text(period == .monthly ? "per month" : "per year").font(.caption2).foregroundStyle(.secondary)
                        }
                        .padding(28)
                    }
                    .frame(width: 140, height: 140)
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(store.byCategory(nil)) { c in
                            HStack {
                                Circle().fill(c.category.color).frame(width: 10, height: 10)
                                Text(c.category.name).font(.subheadline)
                                Spacer()
                                Text(money(c.monthly * period.scale)).font(.subheadline).fontWeight(.semibold)
                            }
                        }
                    }
                }
                Text(period == .monthly ? "Amounts shown per month" : "Amounts shown per year").font(.caption).foregroundStyle(.secondary)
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
            Text("Coming up").font(.system(.title3, design: .serif)).foregroundStyle(Theme.gold)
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
                    if let url = s.payLink {
                        Link("Pay", destination: url)
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
            }
        }
        .cardStyle()
    }
}

// MARK: - Yearly / monthly breakdown page

enum Period: String, CaseIterable, Identifiable {
    case monthly, yearly
    var id: String { rawValue }
    var label: String { self == .yearly ? "Yearly" : "Monthly" }
    var scale: Double { self == .yearly ? 12 : 1 }
}

struct BreakdownView: View {
    @EnvironmentObject var store: SubscriptionStore
    @State private var period: Period
    let kind: ExpenseKind?
    let category: SubCategory?

    init(initial: Period, kind: ExpenseKind?, category: SubCategory? = nil) {
        _period = State(initialValue: initial)
        self.kind = kind
        self.category = category
    }

    private var isMonthly: Bool { period == .monthly }
    private var total: Double { isMonthly ? store.monthly(kind, category: category) : store.yearly(kind, category: category) }
    private var scale: Double { isMonthly ? 1 : 12 }
    private func amount(_ s: Subscription) -> Double { isMonthly ? s.monthlyCost : s.yearlyCost }
    private var headerColors: [Color] {
        (category != nil ? [Color.teal, Color.green] : (kind?.colors ?? [.indigo, .purple])).map { $0.opacity(0.28) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Period", selection: $period) {
                    ForEach(Period.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)

                VStack(spacing: 4) {
                    Text(money(total)).font(.system(size: 44, weight: .bold, design: .rounded))
                    Text(isMonthly ? "you pay every month" : "you pay every year").foregroundStyle(.secondary)
                    Text(isMonthly ? "\(money(store.yearly(kind, category: category))) per year" : "\(money(store.monthly(kind, category: category))) per month")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(LinearGradient(colors: headerColors, startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 20))

                if kind == nil && category == nil {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Essential and lifestyle").font(.headline)
                        ForEach(ExpenseKind.allCases) { k in
                            BarRow(color: k.color, title: k.name,
                                   value: isMonthly ? store.monthly(k) : store.yearly(k), total: total)
                        }
                    }
                    .cardStyle()
                }

                if category == .loan {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Your loans").font(.headline)
                        ForEach(store.scoped(nil, category: .loan)) { LoanRow(loan: $0) }
                    }
                    .cardStyle()
                }

                if category == nil {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("By category").font(.headline)
                        ForEach(store.byCategory(kind, category: category)) { c in
                            BarRow(color: c.category.color, title: c.category.name, value: c.monthly * scale, total: total)
                        }
                    }
                    .cardStyle()
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("By card").font(.headline)
                    ForEach(store.byCard(kind, category: category)) { c in
                        BarRow(color: .indigo, title: c.name, value: c.total * scale, total: total)
                    }
                }
                .cardStyle()

                VStack(alignment: .leading, spacing: 12) {
                    Text(isMonthly ? "Each expense per month" : "Each expense per year").font(.headline)
                    ForEach(store.scoped(kind, category: category).sorted { amount($0) > amount($1) }) { s in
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
        .navigationTitle(category != nil ? "Loans" : (kind == nil ? "All expenses" : "\(kind!.name) expenses"))
    }
}

struct LoanRow: View {
    let loan: Subscription

    private func line(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value)
        }
        .font(.subheadline)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                IconBadge(category: loan.category)
                Text(loan.name).fontWeight(.semibold)
                Spacer()
                if let owed = loan.loanOutstanding {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(money(owed)).font(.title3.bold())
                        Text("still owed").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if let progress = loan.loanProgress {
                ProgressView(value: progress)
                Text("\(Int(progress * 100))% paid off").font(.caption).foregroundStyle(.secondary)
            }
            if loan.loanOutstanding == nil {
                Text("Edit this loan to add what you still owe and the interest rate.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            line("Monthly payment", "\(money(loan.price))")
            if let escrow = loan.escrow, escrow > 0 {
                line("Escrow (tax and insurance)", money(escrow))
                line("Principal + interest", money(loan.loanPayment))
            }
            if let rate = loan.interestRate {
                line("Interest rate", "\(rate.formatted(.number.precision(.fractionLength(0...2))))% per year")
            }
            line("Next payment", loan.upcoming.formatted(.dateTime.month(.abbreviated).day().year()))
            if let split = loan.loanNextSplit {
                line("Next payment: principal", money(split.principal))
                line("Next payment: interest", money(split.interest))
            }
            if loan.loanOutstanding != nil {
                if let n = loan.loanMonthsLeft {
                    if n == 0 {
                        Text("This loan is fully paid off.").font(.subheadline).foregroundStyle(.green)
                    } else {
                        line("EMIs left", "\(n)")
                        if let d = loan.loanPayoffDate {
                            line("Paid off by", d.formatted(.dateTime.month(.wide).year()))
                        }
                    }
                } else {
                    Text("Your EMI is lower than the monthly interest, so this balance will not go down. Check the amounts.")
                        .font(.caption).foregroundStyle(.red)
                }
            }
        }
    }
}

// MARK: - Expenses list

struct ExpensesView: View {
    @EnvironmentObject var store: SubscriptionStore
    @AppStorage("overviewPeriod") private var periodRaw = Period.monthly.rawValue
    private var period: Period { Period(rawValue: periodRaw) ?? .monthly }
    @State private var showingAdd = false
    @State private var editing: Subscription?

    private func detail(_ s: Subscription) -> String {
        var parts = [s.cycle == .yearly ? "\(money(s.price)) per year" : "Monthly"]
        parts.append("Next " + s.upcoming.formatted(.dateTime.month(.abbreviated).day()))
        if !s.card.isEmpty { parts.append(s.card) }
        return parts.joined(separator: "  ·  ")
    }

    private func delete(_ s: Subscription) {
        store.items.removeAll { $0.id == s.id }
    }

    @ViewBuilder
    private func section(_ kind: ExpenseKind) -> some View {
        let rows = store.byRenewal.filter { $0.kind == kind }
        if !rows.isEmpty {
            Section {
                ForEach(rows) { s in
                    HStack(spacing: 8) {
                        Button { editing = s } label: { row(s) }
                            .buttonStyle(.plain)
                        if let url = s.payLink {
                            Link(destination: url) { Text("Pay").fontWeight(.semibold) }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                        }
                    }
                        .contextMenu {
                            Button("Edit") { editing = s }
                            if let url = s.payLink {
                                Link("Open payment link", destination: url)
                            }
                            Button("Delete", role: .destructive) { delete(s) }
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", role: .destructive) { delete(s) }
                        }
                }
            } header: {
                HStack {
                    Label(kind.name, systemImage: kind.icon)
                    Spacer()
                    Text(period == .monthly ? "\(money(store.monthly(kind))) per month" : "\(money(store.yearly(kind))) per year")
                }
            }
        }
    }

    private func row(_ s: Subscription) -> some View {
        HStack(spacing: 12) {
            IconBadge(category: s.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.name).fontWeight(.medium)
                Text(detail(s)).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(money(period == .monthly ? s.monthlyCost : s.yearlyCost)).fontWeight(.semibold)
                Text(period == .monthly ? "per month" : "per year").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("Show amounts", selection: $periodRaw) {
                    ForEach(Period.allCases) { Text($0.label).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                if store.items.isEmpty {
                    Text("Nothing here yet. Tap + to add your first expense.")
                        .foregroundStyle(.secondary)
                }
                ForEach(ExpenseKind.allCases) { section($0) }
            }
            .scrollContentBackground(.hidden)
            .background(Backdrop())
            .navigationTitle("Expenses")
            .toolbar {
                Button { showingAdd = true } label: { Image(systemName: "plus.circle.fill") }
                    .accessibilityLabel("Add expense")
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
    @EnvironmentObject var store: SubscriptionStore
    @State private var importing = false
    @State private var backupURL: URL?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Check-in reminders", isOn: $reminderOn)
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("Reminds you at 9:00 AM on the 1st, 10th, 15th, 22nd and the last day of every month.")
                }
                Section {
                    if let url = backupURL {
                        ShareLink(item: url) { Label("Export backup", systemImage: "square.and.arrow.up") }
                    }
                    Button { importing = true } label: { Label("Import backup", systemImage: "square.and.arrow.down") }
                } header: {
                    Text("Backup and move data")
                } footer: {
                    Text("Export on one device, send the file with AirDrop, then import it on the other. Importing replaces what is on this device. Delete the file after you are done.")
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
            .onAppear { backupURL = store.backupFile() }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                if case .success(let url) = result {
                    if let n = store.restore(from: url) {
                        message = "Imported \(n) expenses."
                        backupURL = store.backupFile()
                    } else {
                        message = "That file is not a valid backup."
                    }
                }
            }
            .alert("Backup", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK") {}
            } message: {
                Text(message ?? "")
            }
            .onChange(of: reminderOn) { on in
                on ? Reminder.enable() : Reminder.disable()
            }
        }
    }
}

// MARK: - Calendar and monthly check-in

extension PayStatus {
    var color: Color {
        switch self {
        case .paid: return Color(hex: 0x5FD3A0)
        case .due: return Theme.gold
        case .overdue: return Color(hex: 0xF08A7A)
        }
    }
}

struct CalendarView: View {
    @EnvironmentObject var store: SubscriptionStore
    @State private var month: Date = {
        let cal = Calendar.current
        return cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
    }()

    private func shift(_ n: Int) {
        month = Calendar.current.date(byAdding: .month, value: n, to: month) ?? month
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    MonthGrid(month: month, shift: shift)
                    DueCard(month: month)
                    LoanConfirmCard()
                    FinishCard(month: month)
                }
                .padding()
            }
            .background(Backdrop())
            .navigationTitle("Calendar")
        }
    }
}

struct MonthGrid: View {
    @EnvironmentObject var store: SubscriptionStore
    let month: Date
    let shift: (Int) -> Void
    private var cal: Calendar { Calendar.current }

    private var days: [Date?] {
        guard let range = cal.range(of: .day, in: .month, for: month) else { return [] }
        let lead = (cal.component(.weekday, from: month) - cal.firstWeekday + 7) % 7
        var out: [Date?] = Array(repeating: nil, count: lead)
        for d in range { out.append(cal.date(byAdding: .day, value: d - 1, to: month)) }
        return out
    }

    private func weekday(_ i: Int) -> String {
        let s = cal.shortWeekdaySymbols
        return s[(i + cal.firstWeekday - 1) % 7].uppercased()
    }

    @ViewBuilder private func cell(_ date: Date?, _ all: [DueRow]) -> some View {
        if let date = date {
            let items = all.filter { cal.isDate($0.date, inSameDayAs: date) }
            let today = cal.isDateInToday(date)
            VStack(spacing: 4) {
                Text("\(cal.component(.day, from: date))")
                    .font(.system(size: 15, weight: today ? .bold : .medium))
                    .foregroundStyle(today ? Color.black.opacity(0.85) : Theme.cream)
                HStack(spacing: 3) {
                    ForEach(0..<min(items.count, 3), id: \.self) { k in
                        Circle()
                            .fill(store.status(items[k].item, on: items[k].date, month: month).color)
                            .frame(width: 6, height: 6)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(today ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Color.white.opacity(0.05)),
                        in: RoundedRectangle(cornerRadius: 12))
        } else {
            Color.clear.frame(height: 46)
        }
    }

    var body: some View {
        let all = store.dueItems(in: month)
        VStack(spacing: 14) {
            HStack {
                Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel("Previous month")
                Spacer()
                Text(month.formatted(.dateTime.month(.wide).year()))
                    .font(.system(size: 26, weight: .semibold, design: .serif))
                    .foregroundStyle(Theme.cream)
                Spacer()
                Button { shift(1) } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel("Next month")
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.gold)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    Text(weekday(i)).font(.caption2).foregroundStyle(Theme.cream.opacity(0.55))
                }
                ForEach(days.indices, id: \.self) { i in
                    cell(days[i], all)
                }
            }

            HStack(spacing: 18) {
                legend(PayStatus.paid.color, "Paid")
                legend(PayStatus.due.color, "Due soon")
                legend(PayStatus.overdue.color, "Overdue")
                Spacer()
            }
            .font(.caption)
            .foregroundStyle(Theme.cream.opacity(0.7))
        }
        .cardStyle()
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 6) { Circle().fill(color).frame(width: 8, height: 8); Text(text) }
    }
}

/// Step 1: tick what you paid this month.
struct DueCard: View {
    @EnvironmentObject var store: SubscriptionStore
    let month: Date

    var body: some View {
        let rows = store.dueItems(in: month)
        let paidCount = rows.filter { store.isPaid($0.item, in: month) }.count
        VStack(alignment: .leading, spacing: 12) {
            Text("1. Mark what you paid")
                .font(.system(.title3, design: .serif)).foregroundStyle(Theme.gold)
            if rows.isEmpty {
                Text("Nothing is due this month.").foregroundStyle(Theme.cream.opacity(0.7))
            } else {
                Text("\(paidCount) of \(rows.count) paid").font(.caption).foregroundStyle(Theme.cream.opacity(0.65))
            }
            ForEach(rows) { row in
                let paid = store.isPaid(row.item, in: month)
                HStack(spacing: 12) {
                    Button { store.setPaid(row.item, in: month, !paid) } label: {
                        Image(systemName: paid ? "checkmark.square.fill" : "square")
                            .font(.title3)
                            .foregroundStyle(paid ? Theme.gold : Theme.cream.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(paid ? "Mark as not paid" : "Mark as paid")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.item.name).foregroundStyle(Theme.cream)
                        Text(row.date.formatted(.dateTime.month(.abbreviated).day()))
                            .font(.caption).foregroundStyle(store.status(row.item, on: row.date, month: month).color)
                    }
                    Spacer()
                    Text(money(row.item.price)).fontWeight(.semibold).foregroundStyle(Theme.cream)
                    if let url = row.item.payLink {
                        Link("Pay", destination: url).buttonStyle(.bordered).controlSize(.small)
                    }
                }
            }
        }
        .cardStyle()
    }
}

/// Step 2: confirm each loan balance against your statement.
struct LoanConfirmCard: View {
    @EnvironmentObject var store: SubscriptionStore

    var body: some View {
        let loans = store.loans.filter { $0.loanOutstanding != nil }
        VStack(alignment: .leading, spacing: 12) {
            Text("2. Confirm loan balances")
                .font(.system(.title3, design: .serif)).foregroundStyle(Theme.gold)
            if loans.isEmpty {
                Text("Add a loan with its balance and rate to track it here.")
                    .foregroundStyle(Theme.cream.opacity(0.7))
            }
            ForEach(loans) { loan in
                LoanConfirmRow(loan: loan)
            }
            if !loans.isEmpty {
                Text("Type the number from your statement if it is different from the estimate.")
                    .font(.caption).foregroundStyle(Theme.cream.opacity(0.6))
            }
        }
        .cardStyle()
    }
}

struct LoanConfirmRow: View {
    @EnvironmentObject var store: SubscriptionStore
    let loan: Subscription
    @State private var text = ""
    @State private var saved = false

    private func confirm(_ estimate: Double) {
        let typed = Double(text.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces))
        guard let i = store.items.firstIndex(where: { $0.id == loan.id }) else { return }
        store.items[i].loanBalance = typed ?? estimate
        store.items[i].balanceDate = Date()
        text = ""
        saved = true
    }

    var body: some View {
        let estimate = loan.loanOutstanding ?? 0
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(loan.name).foregroundStyle(Theme.cream)
                Spacer()
                Text("App estimate \(money(estimate))")
                    .font(.caption).foregroundStyle(Theme.cream.opacity(0.65))
            }
            HStack {
                TextField(String(format: "%.2f", estimate), text: $text)
                    .decimalKeyboard()
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: text) { _ in saved = false }
                Button(saved ? "Saved" : (text.isEmpty ? "Looks right" : "Save balance")) { confirm(estimate) }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

/// Step 3: finish the month.
struct FinishCard: View {
    @EnvironmentObject var store: SubscriptionStore
    let month: Date

    var body: some View {
        let name = month.formatted(.dateTime.month(.wide))
        let done = store.isDone(month)
        Button { store.setDone(month, !done) } label: {
            Label(done ? "\(name) check-in done" : "Finish \(name) check-in",
                  systemImage: done ? "checkmark.seal.fill" : "checkmark.circle")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(done ? Theme.gold : Color.black.opacity(0.85))
                .background(done ? AnyShapeStyle(Theme.card) : AnyShapeStyle(Theme.goldGradient),
                            in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
