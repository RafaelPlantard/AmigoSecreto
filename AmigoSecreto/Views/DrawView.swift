import SwiftData
import SwiftUI

struct DrawView: View {
    @Bindable var group: GiftGroup
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var rouletteName: String?
    @State private var isSpinning = false
    @State private var landCount = 0
    @State private var ringPulse = false
    @State private var showConfetti = false
    @State private var confirmRestart = false
    @State private var spinTask: Task<Void, Never>?

    private var total: Int { group.participants.count }
    private var current: Participant? { group.drawnParticipants.last }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                stage
                order
            }
            .padding(.horizontal, Theme.margin)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .festiveBackground()
        .navigationTitle("\(group.emoji) \(group.name)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Mais", systemImage: "ellipsis.circle") {
                    Button("Recomeçar sorteio", systemImage: "arrow.counterclockwise", role: .destructive) {
                        confirmRestart = true
                    }
                    .disabled(!group.hasStartedDraw || isSpinning)
                }
            }
        }
        .safeAreaInset(edge: .bottom) { actionBar }
        .overlay {
            if showConfetti && !reduceMotion {
                ConfettiView().ignoresSafeArea()
            }
        }
        .confirmationDialog("Apagar a ordem e manter os participantes?", isPresented: $confirmRestart, titleVisibility: .visible) {
            Button("Recomeçar sorteio", role: .destructive, action: restart)
        }
        .sensoryFeedback(.success, trigger: landCount)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            spinTask?.cancel()
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 10) {
            Text(group.isDrawFinished ? "Tudo pronto para a troca!" : "Ordem da troca de presentes")
                .font(.title2.weight(.bold))
                .fontDesign(.rounded)
                .foregroundStyle(Theme.pine)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
            ProgressDots(total: total, drawn: group.drawnCount)
            Text("\(group.drawnCount) de \(total) nomes sorteados")
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(Theme.inkSoft)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Stage

    private var stage: some View {
        ZStack {
            GiftTagShape()
                .fill(Theme.card)
                .shadow(color: Theme.ink.opacity(0.12), radius: 18, y: 10)
            GiftTagShape()
                .strokeBorder(Theme.gold.opacity(ringPulse ? 0.9 : 0.35), lineWidth: ringPulse ? 4 : 2)
                .scaleEffect(ringPulse ? 1.03 : 1)
            eyelet
            stageContent
                .padding(.horizontal, 28)
                .padding(.vertical, 40)
        }
        .frame(maxWidth: 460)
        .frame(minHeight: 260)
        .rotationEffect(.degrees(isSpinning && !reduceMotion ? -1.5 : 0))
        .animation(isSpinning ? .easeInOut(duration: 0.18).repeatForever(autoreverses: true) : .spring(response: 0.42, dampingFraction: 0.68), value: isSpinning)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stageAccessibilityLabel)
    }

    private var eyelet: some View {
        GeometryReader { proxy in
            Circle()
                .strokeBorder(Theme.gold, lineWidth: 4)
                .background(Circle().fill(Theme.cream))
                .frame(width: 22, height: 22)
                .position(x: proxy.size.width - 46, y: 46)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private var stageContent: some View {
        if let rouletteName, isSpinning {
            VStack(spacing: 12) {
                Text("Sorteando…")
                    .font(.headline)
                    .foregroundStyle(Theme.inkSoft)
                Text(rouletteName)
                    .font(Theme.revealFont())
                    .foregroundStyle(Theme.ink.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .id(rouletteName)
                    .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .move(edge: .top).combined(with: .opacity)))
            }
        } else if let current, let position = current.drawPosition {
            VStack(spacing: 12) {
                Text("Vez \(position) de \(total)")
                    .font(.headline.weight(.semibold))
                    .fontDesign(.rounded)
                    .foregroundStyle(Theme.gold)
                    .monospacedDigit()
                Text(current.name)
                    .font(Theme.revealFont())
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .id(current.persistentModelID)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.88).combined(with: .offset(y: 16)).combined(with: .opacity))
            }
        } else {
            VStack(spacing: 14) {
                Image(systemName: "gift.fill")
                    .font(.system(size: 56, weight: .semibold))
                    .foregroundStyle(Theme.brandRed)
                    .symbolEffect(.bounce, value: isSpinning)
                Text("Quem começa?")
                    .font(.largeTitle.weight(.bold))
                    .fontDesign(.rounded)
                    .foregroundStyle(Theme.ink)
                Text("Toque em sortear com todo mundo olhando.")
                    .font(.body)
                    .foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var stageAccessibilityLabel: Text {
        if isSpinning { return Text("Sorteando…") }
        if let current, let position = current.drawPosition {
            return Text("Vez \(position) de \(total): \(current.name)")
        }
        return Text("Quem começa?")
    }

    // MARK: Order list

    @ViewBuilder private var order: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ordem do sorteio")
                .font(.headline)
                .fontDesign(.rounded)
                .foregroundStyle(Theme.pine)
            if group.drawnParticipants.isEmpty {
                Text("A ordem vai aparecer aqui.")
                    .foregroundStyle(Theme.inkSoft)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .cardSurface()
            } else {
                VStack(spacing: 0) {
                    ForEach(drawnVisible.reversed()) { participant in
                        OrderRow(participant: participant, isNewest: participant === current && !group.isDrawFinished)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        if participant !== drawnVisible.first {
                            Divider().overlay(Theme.separator).padding(.leading, 64)
                        }
                    }
                }
                .clipShape(.rect(cornerRadius: Theme.corner))
                .cardSurface()
            }
        }
        .frame(maxWidth: 460)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: group.drawnCount)
    }

    /// Hides the pick that is still behind the roulette, so the list never spoils it.
    private var drawnVisible: [Participant] {
        let drawn = group.drawnParticipants
        return isSpinning ? Array(drawn.dropLast()) : drawn
    }

    // MARK: Actions

    private var actionBar: some View {
        VStack(spacing: 10) {
            if group.isDrawFinished && !isSpinning {
                ShareLink(item: group.shareText) {
                    Label("Compartilhar ordem", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.festive)
            } else {
                Button(action: draw) {
                    Label(isSpinning ? "Sorteando…" : (group.hasStartedDraw ? "Sortear próximo nome" : "Sortear primeiro nome"),
                          systemImage: "gift.fill")
                }
                .buttonStyle(.festive)
                .disabled(isSpinning || !group.canDraw)
            }
            if group.hasStartedDraw {
                HStack(spacing: 10) {
                    Button("Desfazer último", systemImage: "arrow.uturn.backward", action: undo)
                        .buttonStyle(.festiveSecondary)
                    if group.isDrawFinished {
                        Button("Recomeçar", systemImage: "arrow.counterclockwise") { confirmRestart = true }
                            .buttonStyle(.festiveSecondary)
                    }
                }
                .disabled(isSpinning)
            }
        }
        .padding(12)
        .floatingBar()
        .padding(.horizontal, Theme.margin)
        .padding(.bottom, 8)
        .frame(maxWidth: 520)
    }

    private func draw() {
        guard !isSpinning, let pool = Optional(group.remainingParticipants.map(\.name)), !pool.isEmpty else { return }
        // Persist first, animate after: a relaunch mid-animation shows the saved result.
        guard let picked = group.drawNext() else { return }
        try? context.save()

        let isLast = group.isDrawFinished
        if reduceMotion || pool.count == 1 {
            withAnimation(.easeInOut(duration: 0.15)) { landCount += 1 }
            finishLanding(isLast: isLast)
            return
        }

        isSpinning = true
        spinTask = Task { @MainActor in
            var interval = 0.09
            var elapsed = 0.0
            var last = ""
            while elapsed < 1.2, !Task.isCancelled {
                var candidate = pool.randomElement() ?? picked.name
                if pool.count > 1 { while candidate == last { candidate = pool.randomElement() ?? candidate } }
                last = candidate
                withAnimation(.easeOut(duration: interval * 0.8)) { rouletteName = candidate }
                try? await Task.sleep(for: .seconds(interval))
                elapsed += interval
                interval = min(0.22, interval * 1.12)
            }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) {
                isSpinning = false
                rouletteName = nil
            }
            landCount += 1
            finishLanding(isLast: isLast)
        }
    }

    private func finishLanding(isLast: Bool) {
        withAnimation(.easeOut(duration: 0.25)) { ringPulse = true }
        withAnimation(.easeOut(duration: 0.6).delay(0.3)) { ringPulse = false }
        if isLast {
            showConfetti = true
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2.2))
                showConfetti = false
            }
        }
    }

    private func undo() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            group.undoLastDraw()
            showConfetti = false
        }
        try? context.save()
    }

    private func restart() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            group.restartDraw()
            showConfetti = false
        }
        try? context.save()
    }
}

private struct OrderRow: View {
    let participant: Participant
    let isNewest: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text("\(participant.drawPosition ?? 0)")
                .font(.headline.weight(.bold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(Theme.gold)
                .frame(minWidth: 28)
            AvatarView(participant: participant, size: 36)
            Text(participant.name)
                .font(.title3.weight(isNewest ? .bold : .medium))
                .fontDesign(.rounded)
                .foregroundStyle(Theme.ink)
            Spacer(minLength: 0)
            if isNewest {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.brandRed)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(isNewest ? Theme.brandRed.opacity(0.07) : .clear)
        .accessibilityElement(children: .combine)
    }
}

/// Paper gift tag: rounded rectangle with the top-right corner clipped.
struct GiftTagShape: InsettableShape {
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let radius: CGFloat = 26
        let clip: CGFloat = 54
        var path = Path()
        path.move(to: CGPoint(x: r.minX + radius, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX - clip, y: r.minY))
        path.addLine(to: CGPoint(x: r.maxX, y: r.minY + clip))
        path.addLine(to: CGPoint(x: r.maxX, y: r.maxY - radius))
        path.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.maxX - radius, y: r.maxY), radius: radius)
        path.addLine(to: CGPoint(x: r.minX + radius, y: r.maxY))
        path.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY - radius), radius: radius)
        path.addLine(to: CGPoint(x: r.minX, y: r.minY + radius))
        path.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.minX + radius, y: r.minY), radius: radius)
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> GiftTagShape {
        var copy = self
        copy.inset += amount
        return copy
    }
}

#Preview("Mid draw") {
    NavigationStack { DrawView(group: PreviewData.familyGroup) }
        .modelContainer(PreviewData.container)
}
