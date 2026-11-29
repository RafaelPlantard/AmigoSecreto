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
    @State private var revealLastOnTag = false

    private var total: Int { group.participants.count }
    private var current: Participant? { group.drawnParticipants.last }
    /// Draw count as the family sees it: the pick behind the roulette isn't revealed yet.
    private var visibleDrawn: Int { isSpinning && !revealLastOnTag ? group.drawnCount - 1 : group.drawnCount }
    private var showsFinished: Bool { group.isDrawFinished && !isSpinning }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                if showsFinished {
                    finishedCard
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                } else {
                    stage
                }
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
        .overlay(alignment: .top) {
            if showConfetti && !reduceMotion {
                // Kept to the top of the screen so it never covers the buttons.
                ConfettiView()
                    .frame(height: 420)
                    .ignoresSafeArea()
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: showsFinished)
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
            Text(showsFinished ? "Tudo pronto para a troca!" : "Ordem da troca de presentes")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
            ProgressDots(total: total, drawn: visibleDrawn)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(visibleDrawn) de \(total) nomes sorteados"))
    }

    // MARK: Stage

    private var stage: some View {
        ZStack {
            GiftTagShape()
                .fill(Theme.card)
                .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
            GiftTagShape()
                .strokeBorder(Theme.gold.opacity(ringPulse ? 0.9 : 0.25), lineWidth: ringPulse ? 3 : 1)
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
                .background(Circle().fill(Theme.background))
                .frame(width: 22, height: 22)
                .position(x: proxy.size.width - 46, y: 46)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private var stageContent: some View {
        if let rouletteName, isSpinning, !revealLastOnTag {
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
                    .font(.system(size: 56))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Theme.brandRed)
                    .symbolEffect(.bounce, value: isSpinning)
                Text("Quem começa?")
                    .font(.largeTitle.weight(.bold))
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

    // MARK: Finished

    private var finishedCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "party.popper.fill")
                .font(.system(size: 40))
                .symbolRenderingMode(.multicolor)
                .symbolEffect(.bounce, value: showsFinished)
            if let first = group.drawnParticipants.first {
                Text("Quem começa a troca:")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                Text(first.name)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
        .background(GiftTagShape().fill(Theme.card).shadow(color: .black.opacity(0.06), radius: 12, y: 4))
        .overlay(GiftTagShape().strokeBorder(Theme.gold.opacity(0.25), lineWidth: 1))
        .frame(maxWidth: 460)
        .accessibilityElement(children: .combine)
    }

    // MARK: Order list

    @ViewBuilder private var order: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ordem do sorteio")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.inkSoft)
                .textCase(.uppercase)
                .padding(.leading, 16)
            if group.drawnParticipants.isEmpty {
                Text("A ordem vai aparecer aqui.")
                    .foregroundStyle(Theme.inkSoft)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .cardSurface()
            } else {
                VStack(spacing: 0) {
                    // While drawing, newest on top; once finished, first to last.
                    let rows = showsFinished ? drawnVisible : drawnVisible.reversed()
                    ForEach(rows) { participant in
                        OrderRow(participant: participant, isNewest: participant === current && !showsFinished)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        if participant !== rows.last {
                            Divider().padding(.leading, 104)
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
        return isSpinning && !revealLastOnTag ? Array(drawn.dropLast()) : drawn
    }

    // MARK: Actions

    private var actionBar: some View {
        VStack(spacing: 10) {
            if showsFinished {
                ShareLink(item: group.shareText) {
                    FullWidthLabel { Label("Compartilhar ordem", systemImage: "square.and.arrow.up") }
                }
                .primaryAction()
            } else {
                Button(action: draw) {
                    FullWidthLabel {
                        Label(isSpinning ? "Sorteando…" : (group.hasStartedDraw ? "Sortear próximo nome" : "Sortear primeiro nome"),
                              systemImage: "gift.fill")
                    }
                }
                .primaryAction()
                .disabled(isSpinning || !group.canDraw)
            }
            if group.hasStartedDraw {
                Button("Desfazer último", systemImage: "arrow.uturn.backward", action: undo)
                    .secondaryAction()
                    .disabled(isSpinning)
            }
        }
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
            // Nothing to spin through: reveal straight away, and hold the last name for a beat.
            withAnimation(.easeInOut(duration: 0.15)) {
                landCount += 1
                if isLast { isSpinning = true; revealLastOnTag = true }
            }
            finishLanding(isLast: isLast)
            if isLast {
                spinTask = Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.2))
                    revealLastOnTag = false
                    isSpinning = false
                }
            }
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
                rouletteName = nil
                if !isLast { isSpinning = false }
            }
            if isLast {
                // Let the family see the last name on the tag for a beat.
                withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) { revealLastOnTag = true }
                try? await Task.sleep(for: .seconds(1.2))
                revealLastOnTag = false
                isSpinning = false
            }
            landCount += 1
            finishLanding(isLast: isLast)
        }
    }

    private func finishLanding(isLast: Bool) {
        if let current, let position = current.drawPosition {
            AccessibilityNotification.Announcement(String(localized: "Vez \(position) de \(total): \(current.name)")).post()
        }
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
                .font(.subheadline.weight(.semibold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(Theme.gold)
                .frame(minWidth: 28)
            AvatarView(participant: participant, size: 36)
            Text(participant.name)
                .font(.body.weight(isNewest ? .semibold : .regular))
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
        .background(isNewest ? Theme.brandRed.opacity(0.08) : .clear)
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
