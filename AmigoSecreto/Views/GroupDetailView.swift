import SwiftData
import SwiftUI

struct GroupDetailView: View {
    @Bindable var group: GiftGroup
    @Environment(\.modelContext) private var context

    @State private var newName = ""
    @State private var duplicateWarning: String?
    @State private var pendingDuplicate: String?
    @State private var isTyping = false
    @State private var renaming: Participant?
    @State private var renameText = ""
    @State private var isEditingGroup = false
    @State private var isDrawing = false
    @State private var addedCount = 0

    private var isLocked: Bool { group.hasStartedDraw }

    var body: some View {
        List {
            if !isLocked {
                Section {
                    entryField
                    if let duplicateWarning {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(duplicateWarning, systemImage: "exclamationmark.bubble.fill")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Theme.gold)
                            if pendingDuplicate != nil {
                                Button("Adicionar assim mesmo") { add(allowDuplicate: true) }
                                    .buttonStyle(.festiveSecondary)
                            }
                        }
                        .listRowBackground(Theme.card)
                    }
                } footer: {
                    HStack {
                        Text("Tem uma lista? Cole um nome por linha.")
                            .foregroundStyle(Theme.inkSoft)
                        Spacer()
                        PasteButton(payloadType: String.self) { strings in
                            Task { @MainActor in add(lines: strings.joined(separator: "\n")) }
                        }
                        .labelStyle(.titleAndIcon)
                        .buttonBorderShape(.capsule)
                        .tint(Theme.pine)
                        .controlSize(.small)
                    }
                    .textCase(nil)
                }
            } else {
                Section {
                    Label("Recomece o sorteio para editar os nomes.", systemImage: "lock.fill")
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSoft)
                        .listRowBackground(Theme.card)
                }
            }

            Section {
                if group.participants.isEmpty {
                    Text("Adicione pelo menos 2 pessoas para começar.")
                        .foregroundStyle(Theme.inkSoft)
                        .listRowBackground(Theme.card)
                }
                ForEach(group.sortedParticipants) { participant in
                    ParticipantRow(participant: participant)
                        .listRowBackground(Theme.card)
                        .swipeActions {
                            if !isLocked {
                                Button("Remover", systemImage: "trash", role: .destructive) { remove(participant) }
                                    .tint(Theme.brandRed)
                                Button("Renomear", systemImage: "pencil") { startRename(participant) }
                                    .tint(Theme.pine)
                            }
                        }
                        .contextMenu {
                            if !isLocked {
                                Button("Renomear", systemImage: "pencil") { startRename(participant) }
                                Button("Remover", systemImage: "trash", role: .destructive) { remove(participant) }
                            }
                        }
                }
            } header: {
                Text("Participantes (\(group.participants.count))")
                    .font(.headline)
                    .fontDesign(.rounded)
                    .foregroundStyle(Theme.pine)
                    .textCase(nil)
            }
        }
        .scrollContentBackground(.hidden)
        .festiveBackground()
        .navigationTitle("\(group.emoji) \(group.name)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar grupo", systemImage: "pencil") { isEditingGroup = true }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            if !isTyping {
            Button(action: { isDrawing = true }) {
                Label(ctaTitle, systemImage: group.isDrawFinished ? "list.number" : "sparkles")
            }
            .buttonStyle(.festive)
            .disabled(!group.canDraw)
            .padding(12)
            .floatingBar()
            .padding(.horizontal, Theme.margin)
            .padding(.bottom, 8)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationDestination(isPresented: $isDrawing) {
            DrawView(group: group)
        }
        .sheet(isPresented: $isEditingGroup) {
            GroupFormSheet(group: group) { name, emoji in
                group.name = name
                group.emoji = emoji
                try? context.save()
            }
        }
        .alert("Renomear", isPresented: .init(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Nome", text: $renameText)
            Button("Cancelar", role: .cancel) {}
            Button("Salvar") { commitRename() }
        }
        .sensoryFeedback(.impact(weight: .light, intensity: 0.5), trigger: addedCount)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: group.participants.count)
    }

    private var ctaTitle: LocalizedStringKey {
        if group.isDrawFinished { return "Ver ordem" }
        if group.hasStartedDraw { return "Continuar sorteio" }
        return "Iniciar sorteio"
    }

    private var entryField: some View {
        HStack(spacing: 10) {
            NameEntryField(
                text: $newName,
                placeholder: String(localized: "Nome ou apelido"),
                autofocus: group.participants.isEmpty,
                onEditingChanged: { editing in withAnimation(.easeInOut(duration: 0.2)) { isTyping = editing } },
                onSubmit: { add() }
            )
            .frame(minHeight: 48)
            .onChange(of: newName) { _, value in
                if value != pendingDuplicate { duplicateWarning = nil; pendingDuplicate = nil }
            }
            Button(action: { add() }) {
                Image(systemName: "plus")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.card)
                    .frame(width: 48, height: 48)
                    .background(Theme.brandRed, in: .circle)
            }
            .buttonStyle(.plain)
            .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Adicionar participante")
        }
        .listRowBackground(Theme.card)
    }

    /// Single name typed in the field. Returns true when it was added (the field clears).
    @discardableResult
    private func add(allowDuplicate: Bool = false) -> Bool {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return false }
        if !allowDuplicate, group.contains(name: name) {
            // Keep the text so the host can turn it into a nickname.
            pendingDuplicate = newName
            duplicateWarning = String(localized: "Já tem alguém chamado \(name). Como vocês chamam essa outra pessoa?")
            return false
        }
        group.participants.append(Participant(name: name))
        try? context.save()
        addedCount += 1
        newName = ""
        duplicateWarning = nil
        pendingDuplicate = nil
        return true
    }

    /// Pasted list: one name per line, duplicates skipped and reported.
    private func add(lines text: String) {
        let names = text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        var skipped: [String] = []
        for (offset, name) in names.enumerated() {
            if group.contains(name: name) {
                skipped.append(name)
                continue
            }
            group.participants.append(Participant(name: name, createdAt: .now.addingTimeInterval(Double(offset) / 1000)))
        }
        try? context.save()
        addedCount += 1
        pendingDuplicate = nil
        duplicateWarning = skipped.isEmpty ? nil : String(localized: "Já estavam no grupo: \(skipped.formatted(.list(type: .and)))")
    }

    private func remove(_ participant: Participant) {
        group.participants.removeAll { $0 === participant }
        context.delete(participant)
        try? context.save()
    }

    private func startRename(_ participant: Participant) {
        renameText = participant.name
        renaming = participant
    }

    private func commitRename() {
        let trimmed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let renaming, !trimmed.isEmpty else { return }
        renaming.name = trimmed
        try? context.save()
    }
}

private struct ParticipantRow: View {
    let participant: Participant

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(participant: participant)
            Text(participant.name)
                .font(.title3.weight(.medium))
                .fontDesign(.rounded)
                .foregroundStyle(Theme.ink)
            Spacer(minLength: 0)
            if let position = participant.drawPosition {
                Text("\(position)º")
                    .font(.headline)
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .foregroundStyle(Theme.gold)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        GroupDetailView(group: PreviewData.familyGroup)
    }
    .modelContainer(PreviewData.container)
}
