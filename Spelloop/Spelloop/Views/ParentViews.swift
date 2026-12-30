import SwiftUI

/// The first grown-up to open this chooses the code. After that it is asked for each time.
struct ParentGateView: View {
    @Environment(PlayerStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var entry = ""
    @State private var unlocked = false
    @State private var wrong = false
    @FocusState private var typing: Bool

    var body: some View {
        if unlocked {
            ParentView(onClose: { dismiss() })
        } else {
            NavigationStack {
                VStack(spacing: 18) {
                    Image(systemName: "lock.shield.fill").font(.system(size: 48)).foregroundStyle(Theme.accent)
                    Text("Grown-ups only").font(.title2.bold())
                    Text(store.parentCode == nil ? "Choose a 4-digit code. You will need it next time." : "Enter the parent code.")
                        .multilineTextAlignment(.center).foregroundStyle(.secondary)
                    TextField("Code", text: $entry)
                        .keyboardType(.numberPad)
                        .focused($typing)
                        .multilineTextAlignment(.center)
                        .font(.title.bold())
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                        .frame(maxWidth: 260)
                        .onChange(of: entry) {
                            entry = String(entry.filter { ("0"..."9").contains($0) }.prefix(4))
                            if !entry.isEmpty { wrong = false }
                            if store.parentCode != nil && entry.count == 4 { check() }
                        }
                    if store.parentCode == nil {
                        Button("Save code") { check() }.buttonStyle(.borderedProminent).disabled(entry.count != 4)
                    }
                    if wrong { Text("That code isn't right.").foregroundStyle(Theme.red) }
                    Spacer()
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color(.systemGroupedBackground))
                .navigationTitle("Parent")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
                .onAppear { typing = true }
            }
        }
    }

    private func check() {
        if store.parentCode == nil { store.parentCode = entry }
        if entry == store.parentCode {
            unlocked = true
        } else {
            wrong = true
            entry = ""
        }
    }
}

struct ParentView: View {
    @Environment(PlayerStore.self) private var store
    @Environment(WordBank.self) private var bank
    var onClose: () -> Void
    @State private var listText = ""
    @State private var confirmingClear = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section("Child") {
                    TextField("First name (optional)", text: $store.childName)
                    Picker("School year", selection: $store.year) {
                        ForEach(1...11, id: \.self) { Text("Year \($0)").tag($0) }
                    }
                    if let list = bank.list(for: store.year) {
                        Text("\(list.note) \(list.source).").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section {
                    TextField("island, believe, castle", text: $listText, axis: .vertical)
                        .lineLimit(3...8)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button("Save school list") {
                        store.schoolWords = WordText.parseList(listText)
                        listText = store.schoolWords.joined(separator: ", ")
                    }
                    .disabled(WordText.parseList(listText) == store.schoolWords)
                } header: {
                    Text("This week's spellings")
                } footer: {
                    Text("Up to 40 words, separated by commas or spaces. Words of 3 to 14 letters can go in a puzzle; others are left out. They are used exactly as you type them.")
                }
                Section {
                    Toggle("Timer on levels", isOn: $store.timerOn)
                    Toggle("Sounds and spoken words when found", isOn: $store.soundsOn)
                    Picker("Letters in the grid", selection: $store.letterCase) {
                        ForEach(LetterCase.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                } header: {
                    Text("Game")
                } footer: {
                    Text("Match the year uses lower case for Years 1 and 2, and capitals after that. Turn the timer off if racing the clock is stressful.")
                }
                Section {
                    ShareLink(item: store.insights.summary(name: store.childName, year: store.year)) {
                        Label("Share a progress report", systemImage: "square.and.arrow.up")
                    }
                    .disabled(store.rounds.isEmpty)
                } header: {
                    Text("Report")
                } footer: {
                    Text("Plain text you can send to yourself or a teacher. Nothing is sent unless you share it.")
                }
                Section {
                    Text(bank.source).font(.footnote)
                    Button("Clear all progress", role: .destructive) { confirmingClear = true }
                        .confirmationDialog("Clear every score and star on this device?", isPresented: $confirmingClear, titleVisibility: .visible) {
                            Button("Clear all progress", role: .destructive) { store.clearProgress() }
                        }
                } header: {
                    Text("Data")
                } footer: {
                    Text(store.lastSaveWorked
                         ? "Scores and names stay on this device. The app downloads the word list from smftech.co.uk and sends nothing about your child."
                         : "The last save did not work. Check that this device has free space.")
                }
            }
            .navigationTitle("Parent")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", action: onClose) } }
            .onAppear { listText = store.schoolWords.joined(separator: ", ") }
        }
    }
}
