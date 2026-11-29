import SwiftData
import SwiftUI

struct GroupsListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \GiftGroup.createdAt, order: .reverse) private var groups: [GiftGroup]

    @State private var path: [GiftGroup] = []
    @State private var isCreating = false
    @State private var editing: GiftGroup?
    @State private var pendingDelete: GiftGroup?

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if groups.isEmpty {
                    EmptyStateView(
                        symbol: "gift.fill",
                        title: "Quem vai primeiro?",
                        message: "Crie um grupo para sortear a ordem da troca de presentes."
                    ) {
                        Button { isCreating = true } label: {
                            FullWidthLabel { Label("Criar primeiro grupo", systemImage: "plus") }
                        }
                        .primaryAction()
                        .frame(maxWidth: 320)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    list
                }
            }
            .festiveBackground()
            .navigationTitle("Amigo Secreto")
            .toolbar {
                if !groups.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Novo grupo", systemImage: "plus") { isCreating = true }
                    }
                }
            }
            .navigationDestination(for: GiftGroup.self) { group in
                GroupDetailView(group: group)
            }
            .sheet(isPresented: $isCreating) {
                GroupFormSheet(group: nil) { name, emoji in
                    let group = GiftGroup(name: name, emoji: emoji)
                    context.insert(group)
                    try? context.save()
                    path.append(group)
                }
            }
            .sheet(item: $editing) { group in
                GroupFormSheet(group: group) { name, emoji in
                    group.name = name
                    group.emoji = emoji
                    try? context.save()
                }
            }
            .confirmationDialog(
                "Apagar este grupo?",
                isPresented: .init(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                titleVisibility: .visible,
                presenting: pendingDelete
            ) { group in
                Button("Apagar \(group.name)", role: .destructive) {
                    context.delete(group)
                    try? context.save()
                }
            } message: { _ in
                Text("Os participantes e a ordem do sorteio também serão apagados.")
            }
        }
    }

    private var list: some View {
        List {
            ForEach(groups) { group in
                NavigationLink(value: group) {
                    GroupRow(group: group)
                }
                .listRowBackground(Theme.card)
                .swipeActions {
                    Button("Apagar", systemImage: "trash", role: .destructive) { pendingDelete = group }
                        .tint(Theme.brandRed)
                }
                .contextMenu {
                    Button("Editar grupo", systemImage: "pencil") { editing = group }
                    Button("Apagar", systemImage: "trash", role: .destructive) { pendingDelete = group }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }
}

private struct GroupRow: View {
    let group: GiftGroup

    var body: some View {
        HStack(spacing: 14) {
            Text(group.emoji)
                .font(.system(size: 24))
                .frame(width: 44, height: 44)
                .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(group.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                status
                    .font(.subheadline)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var status: some View {
        let total = group.participants.count
        if group.isDrawFinished {
            Label("Ordem pronta", systemImage: "checkmark.seal.fill")
                .foregroundStyle(Theme.pine)
        } else if group.hasStartedDraw {
            Label("\(group.drawnCount) de \(total) sorteados", systemImage: "sparkles")
                .foregroundStyle(Theme.inkSoft)
        } else {
            Text("\(total) participantes")
                .foregroundStyle(Theme.inkSoft)
        }
    }
}

struct GroupFormSheet: View {
    let group: GiftGroup?
    let onSave: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var emoji = "🎄"
    @FocusState private var focused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Nome do grupo") {
                    TextField("Ex.: Natal da Família", text: $name)
                        .focused($focused)
                        .submitLabel(.done)
                        .onSubmit(save)
                }
                Section("Emoji") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(Theme.groupEmojis, id: \.self) { item in
                            Button {
                                emoji = item
                            } label: {
                                Text(item)
                                    .font(.system(size: 28))
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .background(emoji == item ? Theme.brandRed.opacity(0.12) : .clear, in: .rect(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(emoji == item ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .scrollContentBackground(.hidden)
            .festiveBackground()
            .navigationTitle(group == nil ? "Novo grupo" : "Editar grupo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(group == nil ? "Criar" : "Salvar", action: save)
                        .disabled(trimmed.isEmpty)
                }
            }
            .onAppear {
                if let group {
                    name = group.name
                    emoji = group.emoji
                }
                focused = true
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        onSave(trimmed, emoji)
        dismiss()
    }
}

#Preview("Groups") {
    GroupsListView()
        .modelContainer(PreviewData.container)
}

#Preview("Empty") {
    GroupsListView()
        .modelContainer(for: [GiftGroup.self, Participant.self], inMemory: true)
}
