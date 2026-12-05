import SwiftUI
import Combine
import LimitBreakCore

struct PowerLevelRingView: View {
    let initial: String
    let progressPercent: Double
    let accentColor: Color
    var size: CGFloat = 150
    var strokeWidth: CGFloat = 6

    private var fraction: CGFloat {
        min(1, max(0, CGFloat(progressPercent / 100.0)))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: strokeWidth)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(
                    accentColor,
                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.5), value: fraction)
            Text(initial)
                .font(.system(size: size * 0.32, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
        .shadow(color: accentColor.opacity(0.45), radius: 14)
    }
}

struct RadarChartView: View {
    let pillarXP: PillarXP
    var size: CGFloat = 240
    private let maxValue: Double = 400.0

    var body: some View {
        VStack(spacing: 12) {
            Text("SKILL BALANCE")
                .font(.caption.weight(.heavy))
                .tracking(2)
                .foregroundColor(LBTheme.textSecondary)

            ZStack {
                Canvas { context, canvasSize in
                    let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                    let maxRadius = min(canvasSize.width, canvasSize.height) * 0.34

                    for (index, scale) in [0.25, 0.5, 0.75, 1.0].enumerated() {
                        let r = maxRadius * scale
                        var diamond = Path()
                        diamond.move(to: CGPoint(x: center.x, y: center.y - r))
                        diamond.addLine(to: CGPoint(x: center.x + r, y: center.y))
                        diamond.addLine(to: CGPoint(x: center.x, y: center.y + r))
                        diamond.addLine(to: CGPoint(x: center.x - r, y: center.y))
                        diamond.closeSubpath()
                        if index.isMultiple(of: 2) {
                            context.fill(diamond, with: .color(Color.white.opacity(0.03)))
                        }
                        context.stroke(diamond, with: .color(Color.white.opacity(0.12)), lineWidth: 1)
                    }

                    var axes = Path()
                    axes.move(to: CGPoint(x: center.x, y: center.y - maxRadius))
                    axes.addLine(to: CGPoint(x: center.x, y: center.y + maxRadius))
                    axes.move(to: CGPoint(x: center.x - maxRadius, y: center.y))
                    axes.addLine(to: CGPoint(x: center.x + maxRadius, y: center.y))
                    context.stroke(axes, with: .color(Color.white.opacity(0.12)), lineWidth: 1)

                    let top = point(value: pillarXP.physical, angleDegrees: -90, center: center, maxRadius: maxRadius)
                    let right = point(value: pillarXP.mental, angleDegrees: 0, center: center, maxRadius: maxRadius)
                    let bottom = point(value: pillarXP.wealth, angleDegrees: 90, center: center, maxRadius: maxRadius)
                    let left = point(value: pillarXP.vitality, angleDegrees: 180, center: center, maxRadius: maxRadius)

                    var dataPath = Path()
                    dataPath.move(to: top)
                    dataPath.addLine(to: right)
                    dataPath.addLine(to: bottom)
                    dataPath.addLine(to: left)
                    dataPath.closeSubpath()

                    context.fill(dataPath, with: .color(LBTheme.indigo.opacity(0.28)))
                    context.stroke(
                        dataPath,
                        with: .color(LBTheme.indigo),
                        style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)
                    )

                    let dots: [(CGPoint, Color)] = [
                        (top, Pillar.physical.color),
                        (right, Pillar.mental.color),
                        (bottom, Pillar.wealth.color),
                        (left, Pillar.vitality.color),
                    ]
                    for (pt, color) in dots {
                        let rect = CGRect(x: pt.x - 5, y: pt.y - 5, width: 10, height: 10)
                        context.fill(Path(ellipseIn: rect), with: .color(color))
                        context.stroke(Path(ellipseIn: rect), with: .color(.white), lineWidth: 1.5)
                    }
                }
                .frame(width: size, height: size)

                VStack {
                    Text("PHYSICAL")
                        .font(.system(size: 9, weight: .black))
                        .tracking(1)
                        .foregroundColor(Pillar.physical.color)
                    Spacer()
                    Text("WEALTH")
                        .font(.system(size: 9, weight: .black))
                        .tracking(1)
                        .foregroundColor(Pillar.wealth.color)
                }
                .frame(height: size - 16)

                HStack {
                    Text("VITALITY")
                        .font(.system(size: 9, weight: .black))
                        .tracking(1)
                        .foregroundColor(Pillar.vitality.color)
                    Spacer()
                    Text("MENTAL")
                        .font(.system(size: 9, weight: .black))
                        .tracking(1)
                        .foregroundColor(Pillar.mental.color)
                }
                .frame(width: size - 4)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .lbCard()
    }

    private func point(value: Int, angleDegrees: Double, center: CGPoint, maxRadius: CGFloat) -> CGPoint {
        let ratio = min(1.0, max(0.03, Double(value) / maxValue))
        let radians = angleDegrees * (.pi / 180.0)
        let r = CGFloat(ratio) * maxRadius
        return CGPoint(
            x: center.x + r * CGFloat(cos(radians)),
            y: center.y + r * CGFloat(sin(radians))
        )
    }
}

struct LevelUpOverlay: View {
    let level: Int
    var pendingCount: Int = 1
    var isReplay = false
    var startingXP: Int? = nil
    var endingXP: Int? = nil
    var isLastAwardThreshold = true
    var hapticsEnabled = false
    let onDismiss: () -> Void

    private enum Phase: Int { case charging, compressing, impact, reward }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 66
    @AccessibilityFocusState private var rewardFocused: Bool
    @State private var phase: Phase = .charging
    @State private var displayedXP = 0.0
    @State private var shock = 0.0
    @State private var shockVisible = false
    @State private var ready = false
    @State private var hapticPlayed = false
    @State private var runID = UUID()

    private var tier: EvolutionTier { EvolutionTier.at(level: level) }
    private var tierUnlocked: Bool { level == tier.firstLevel }
    private var firstForm: Bool { level <= 1 }
    private var oldLevel: Int { max(1, level - 1) }
    private var threshold: Int { ProgressionEngine.avatarLevels[min(ProgressionEngine.totalAvatarLevels, max(1, level)) - 1].xpRequired }
    private var oldThreshold: Int { ProgressionEngine.avatarLevels[oldLevel - 1].xpRequired }
    private var segmentStartXP: Int { max(oldThreshold, min(threshold, startingXP ?? oldThreshold)) }
    private var hasLiveReceipt: Bool { !isReplay && startingXP != nil && endingXP != nil }
    private var finalDisplayXP: Int { hasLiveReceipt && isLastAwardThreshold ? max(threshold, endingXP ?? threshold) : threshold }
    private var eventGain: Int { max(0, (endingXP ?? threshold) - (startingXP ?? threshold)) }
    private var impacted: Bool { phase.rawValue >= Phase.impact.rawValue }
    private var impactColor: Color { level >= 13 ? LBTheme.gold : tier.color }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                LBTheme.deepBackground.ignoresSafeArea()
                RadialGradient(colors: [tier.color.opacity(impacted ? 0.14 : 0.05), .clear], center: .center, startRadius: 8, endRadius: geometry.size.height * 0.55)
                    .ignoresSafeArea().accessibilityHidden(true)
                ScrollView {
                    VStack(spacing: 12) {
                        heading
                        if !firstForm { thresholdMeter }
                        transformation
                            .frame(height: dynamicTypeSize.isAccessibilitySize ? 220 : min(340, max(180, geometry.size.height - 440)))
                        rewardPlaque
                            .opacity(phase == .reward ? 1 : 0)
                            .offset(y: reduceMotion ? 0 : (phase == .reward ? 0 : 12))
                            .accessibilityHidden(!ready)
                    }
                    .padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 12)
                    .frame(maxWidth: 540).frame(maxWidth: .infinity)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    Button {
                        if ready { onDismiss() } else { finishWithoutMotion() }
                    } label: {
                        Text(ready ? (isReplay ? "Close replay" : (pendingCount > 1 ? "Next evolution" : "Keep going")) : "Skip animation")
                            .font(.headline).frame(maxWidth: .infinity).padding(16)
                            .foregroundColor(LBTheme.background)
                            .background(impactColor, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .accessibilityIdentifier(ready ? "evolutionContinueButton" : "evolutionSkipButton")
                    .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 10)
                    .background(LBTheme.deepBackground)
                }
            }
        }
        .task(id: "\(level)-\(reduceMotion)") { await animateEvolution() }
        .onChange(of: scenePhase) { value in if value != .active { finishWithoutMotion() } }
        .onDisappear { runID = UUID() }
        .accessibilityAddTraits(.isModal)
    }

    private var heading: some View {
        VStack(spacing: 2) {
            Text(impacted ? (firstForm ? "YOUR FIRST FORM" : "LEVEL UP!") : (isReplay ? "Evolution replay" : "Charging your next level"))
                .font(impacted ? .title3.weight(.black) : .subheadline.weight(.semibold))
                .foregroundColor(impacted ? .white : tier.color)
            Text("\(impacted ? max(1, level) : oldLevel)")
                .font(.system(size: numberSize, weight: .black, design: .rounded)).monospacedDigit()
                .scaleEffect(reduceMotion ? 1 : (impacted ? 1 : 0.9))
            Text(impacted ? (tierUnlocked && !isReplay ? "\(tier.title) unlocked" : tier.title) : EvolutionTier.at(level: oldLevel).title)
                .font(.subheadline.weight(.semibold)).foregroundColor(impactColor)
        }
        .frame(minHeight: 112)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(impacted ? (firstForm ? "Your first form. Level 1, Ember." : "Level up. Level \(level), \(tier.title).") : "Level \(oldLevel). Charging your next threshold.")
        .accessibilityFocused($rewardFocused)
    }

    private var thresholdMeter: some View {
        EvolutionXPCharge(
            xp: displayedXP, oldThreshold: oldThreshold, threshold: threshold,
            segmentStart: segmentStartXP, eventGain: eventGain,
            showGain: hasLiveReceipt, showAwardTotal: hasLiveReceipt && isLastAwardThreshold && phase == .reward,
            isReplay: isReplay, color: tier.color
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isReplay ? "Threshold replay. \(threshold) total XP required." : "\(threshold) total XP threshold crossed. \(hasLiveReceipt ? "This step applies \(finalDisplayXP - segmentStartXP) XP from a \(eventGain) XP award." : "") \(hasLiveReceipt && isLastAwardThreshold ? "Total after this award: \(finalDisplayXP) XP." : "")")
    }

    private var transformation: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [tier.color.opacity(0.2), .clear], center: .center, startRadius: 8, endRadius: 130))
                .frame(width: 260, height: 260)
            if !reduceMotion && !firstForm {
                character(level: oldLevel)
                    .scaleEffect(phase == .charging ? 0.80 : 0.08)
                    .saturation(phase == .charging ? 1 : 0)
                    .brightness(phase == .charging ? 0 : -0.7)
                    .opacity(impacted ? 0 : 1)
                Circle().fill(tier.color.opacity(0.8)).frame(width: 68, height: 68)
                    .blur(radius: 14)
                    .scaleEffect(phase == .compressing ? 1 : 0.15)
                    .opacity(phase == .compressing ? 0.7 : 0)
                Circle().stroke(LinearGradient(colors: [LBTheme.gold, tier.color, LBTheme.gold], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: tierUnlocked ? 5 : 3)
                    .frame(width: 150, height: 150).scaleEffect(0.3 + shock * 1.7)
                    .opacity(shockVisible ? 1 - shock : 0)
                EvolutionImpactRays(progress: shock, color: impactColor, count: level >= 13 ? 24 : 16)
                    .opacity(shockVisible ? 1 : 0)
            }
            character(level: max(1, level))
                .scaleEffect(reduceMotion || firstForm ? 1 : (impacted ? 1 : 0.12))
                .opacity(impacted ? 1 : 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(firstForm ? "Your original Ember character" : "Character evolved from level \(oldLevel) to level \(level)")
    }

    private var rewardPlaque: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: level == 16 ? "sun.max.fill" : (tierUnlocked ? "crown.fill" : "sparkles"))
                    .font(.title2).foregroundColor(impactColor)
                VStack(alignment: .leading, spacing: 3) {
                    Text(EvolutionCollectible.name(for: level)).font(.headline).foregroundColor(.white)
                    Text(isReplay ? "Already collected · Cosmetic replay" : (tierUnlocked ? "\(tier.title) title and signature gear earned" : "Signature gear earned"))
                        .font(.caption).foregroundColor(LBTheme.textSecondary)
                }
                Spacer(minLength: 0)
            }
            if !isReplay && pendingCount > 1 {
                Text("\(pendingCount - 1) more \(pendingCount == 2 ? "evolution" : "evolutions") waiting")
                    .font(.caption).foregroundColor(LBTheme.textSecondary)
            }
        }.padding(14).frame(maxWidth: .infinity)
            .lbCard(border: impactColor.opacity(0.5), background: LBTheme.surfaceElevated, cornerRadius: 18)
    }

    private func character(level: Int) -> some View {
        Image(ProgressionEngine.avatarLevels[min(ProgressionEngine.totalAvatarLevels, max(1, level)) - 1].assetName)
            .resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @MainActor private func animateEvolution() async {
        guard !ready else { return }
        let run = UUID()
        runID = run
        guard !reduceMotion && !firstForm else {
            finishWithoutMotion()
            if !firstForm { playImpactHaptic() }
            return
        }
        phase = .charging; displayedXP = Double(segmentStartXP); shock = 0; shockVisible = false; ready = false
        do {
            // Let the old form and its real pre-award XP render before charging.
            try await Task.sleep(nanoseconds: 50_000_000)
            guard isCurrent(run) else { return }
            withAnimation(.easeInOut(duration: 0.75)) { displayedXP = Double(threshold) }
            try await Task.sleep(nanoseconds: 750_000_000)
            guard isCurrent(run) else { return }
            withAnimation(.easeIn(duration: 0.22)) { phase = .compressing }
            try await Task.sleep(nanoseconds: 220_000_000)
            guard isCurrent(run) else { return }
            shockVisible = true
            withAnimation(.spring(response: 0.43, dampingFraction: 0.64)) { phase = .impact }
            playImpactHaptic()
            try await Task.sleep(nanoseconds: 30_000_000)
            guard isCurrent(run) else { return }
            withAnimation(.easeOut(duration: 0.53)) { shock = 1 }
            try await Task.sleep(nanoseconds: 530_000_000)
            guard isCurrent(run) else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                phase = .reward
                displayedXP = Double(finalDisplayXP)
            }
            try await Task.sleep(nanoseconds: 300_000_000)
            guard isCurrent(run) else { return }
            ready = true
            rewardFocused = true
        } catch { return }
    }

    @MainActor private func isCurrent(_ run: UUID) -> Bool {
        !Task.isCancelled && runID == run && !reduceMotion && scenePhase == .active
    }

    @MainActor private func finishWithoutMotion() {
        runID = UUID()
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            phase = .reward; displayedXP = Double(finalDisplayXP); shock = 1; shockVisible = false; ready = true
        }
        rewardFocused = true
    }

    @MainActor private func playImpactHaptic() {
        guard !isReplay && hapticsEnabled && !hapticPlayed && scenePhase == .active else { return }
        hapticPlayed = true
        LBHaptics.impact(tierUnlocked || level >= 13 ? .heavy : .medium, enabled: true)
    }
}

// A single interpolated XP value drives both the digits and fill on iOS 16+.
private struct EvolutionXPCharge: View, Animatable {
    var xp: Double
    let oldThreshold: Int
    let threshold: Int
    let segmentStart: Int
    let eventGain: Int
    let showGain: Bool
    let showAwardTotal: Bool
    let isReplay: Bool
    let color: Color

    var animatableData: Double {
        get { xp }
        set { xp = newValue }
    }
    private var displayed: Int { max(segmentStart, Int(xp.rounded(.down))) }
    private var fraction: Double { min(1, max(0, (xp - Double(oldThreshold)) / Double(max(1, threshold - oldThreshold)))) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(showAwardTotal ? "Total after this award" : (isReplay ? "Threshold replay" : "Threshold charge"))
                .font(.caption).foregroundColor(LBTheme.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(displayed)").font(.title2.weight(.bold)).monospacedDigit().foregroundColor(.white)
                Text(showAwardTotal ? "total XP" : "/ \(threshold) XP")
                    .font(.subheadline).monospacedDigit().foregroundColor(LBTheme.textSecondary)
                Spacer(minLength: 0)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(LBTheme.surface)
                    Capsule().fill(LinearGradient(colors: [color, LBTheme.gold], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geometry.size.width * fraction)
                }.clipShape(Capsule())
            }.frame(height: 12)
            if showGain {
                HStack(alignment: .firstTextBaseline) {
                    Text("+\(max(0, displayed - segmentStart)) XP gained").font(.caption.weight(.bold)).monospacedDigit().foregroundColor(color)
                    Spacer(minLength: 4)
                    Text("Share of \(eventGain) XP award").font(.caption2).foregroundColor(LBTheme.textSecondary)
                }
                if showAwardTotal && displayed > threshold {
                    Text("Threshold \(threshold) crossed · \(displayed - threshold) XP beyond it")
                        .font(.caption2).monospacedDigit().foregroundColor(LBTheme.textSecondary)
                }
            }
        }
    }
}

private struct EvolutionImpactRays: View {
    let progress: Double
    let color: Color
    let count: Int
    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { index in
                Capsule().fill(index.isMultiple(of: 3) ? LBTheme.gold : color)
                    .frame(width: index.isMultiple(of: 3) ? 3 : 2, height: index.isMultiple(of: 3) ? 20 : 11)
                    .offset(y: -(55 + 105 * progress))
                    .rotationEffect(.degrees(Double(index) * 360 / Double(count)))
            }
        }.opacity((1 - progress) * 0.8).accessibilityHidden(true)
    }
}

struct TaskTimerSheet: View {
    let task: QuestTask
    let chapter: TaskChapter?
    let onComplete: (String?) -> Void

    @Environment(\.dismiss) private var dismiss

    private enum TimerMode: String, CaseIterable {
        case standard = "STANDARD"
        case pomodoro = "POMODORO"
    }

    private enum Phase {
        case setup, running, paused, done
    }

    @State private var phase: Phase = .setup
    @State private var timerMode: TimerMode = .standard
    @State private var durationSeconds: Int
    @State private var workMinutes: Int = 50
    @State private var timeLeft: Int
    @State private var isBreak = false
    @State private var eurekaNote = ""
    @State private var quote: String = LimitBreakCatalog.sageQuotes.first ?? "Focus deeply."

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(task: QuestTask, chapter: TaskChapter? = nil, onComplete: @escaping (String?) -> Void) {
        self.task = task
        self.chapter = chapter
        self.onComplete = onComplete
        let initial = task.timerDurationSeconds ?? 15 * 60
        _durationSeconds = State(initialValue: initial)
        _timeLeft = State(initialValue: initial)
    }

    private var isMental: Bool { task.scope == .mental }

    private var ringColor: Color {
        if isBreak || timerMode == .pomodoro { return LBTheme.emerald }
        return LBTheme.cyan
    }

    private var xpPreview: Int {
        if let chapter {
            return chapter.xpReward ?? Int(ceil(Double(task.xpReward) / Double(max(1, task.chapters.count))))
        }
        return task.xpReward
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LBTheme.background.ignoresSafeArea()
                if phase == .done {
                    doneView
                } else if phase == .setup {
                    setupView
                } else {
                    runningView
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if phase != .done {
                        Button("Close") { dismiss() }
                    }
                }
            }
        }
        .onAppear {
            quote = LimitBreakCatalog.sageQuotes.randomElement() ?? quote
        }
        .onReceive(ticker) { _ in
            guard phase == .running else { return }
            if timeLeft > 1 {
                timeLeft -= 1
            } else if timerMode == .pomodoro {
                if isBreak {
                    isBreak = false
                    durationSeconds = workMinutes * 60
                    timeLeft = workMinutes * 60
                } else {
                    isBreak = true
                    let breakSeconds = workMinutes == 35 ? 5 * 60 : 10 * 60
                    durationSeconds = breakSeconds
                    timeLeft = breakSeconds
                }
            } else {
                timeLeft = 0
                phase = .done
            }
        }
    }

    private var setupView: some View {
        VStack(spacing: 24) {
            Text(chapter?.title ?? task.title)
                .font(.caption.weight(.bold))
                .tracking(2)
                .foregroundColor(LBTheme.textSecondary)
                .multilineTextAlignment(.center)

            Text("SET TIMER")
                .font(.title2.weight(.black))
                .tracking(4)
                .foregroundColor(.white)

            if isMental {
                Picker("Mode", selection: $timerMode) {
                    ForEach(TimerMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: timerMode) { mode in
                    if mode == .standard {
                        durationSeconds = 15 * 60
                    } else {
                        durationSeconds = workMinutes * 60
                    }
                    timeLeft = durationSeconds
                }
            }

            Text(formatSeconds(durationSeconds))
                .font(.system(size: 58, weight: .black, design: .monospaced))
                .foregroundColor(ringColor)

            HStack(spacing: 10) {
                ForEach(timerMode == .standard ? [5, 10, 15, 20, 30] : [35, 45, 50], id: \.self) { mins in
                    let selected = (timerMode == .standard ? durationSeconds : workMinutes * 60) == mins * 60
                    Button {
                        durationSeconds = mins * 60
                        timeLeft = mins * 60
                        if timerMode == .pomodoro { workMinutes = mins }
                    } label: {
                        Text("\(mins)m")
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(selected ? ringColor.opacity(0.25) : LBTheme.surface)
                            .foregroundColor(selected ? ringColor : .white)
                            .cornerRadius(8)
                    }
                }
            }

            Button {
                timeLeft = durationSeconds
                phase = .running
            } label: {
                Label(timerMode == .pomodoro ? "START SESSION" : "START TIMER", systemImage: "play.fill")
                    .font(.headline.weight(.black))
                    .tracking(2)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(ringColor)
                    .foregroundColor(timerMode == .pomodoro ? .white : .black)
                    .cornerRadius(12)
            }
            Spacer()
        }
        .padding(24)
    }

    private var runningView: some View {
        let progress = durationSeconds > 0 ? Double(durationSeconds - timeLeft) / Double(durationSeconds) : 0
        return VStack(spacing: 32) {
            Text(chapter?.title ?? task.title)
                .font(.caption.weight(.bold))
                .tracking(2)
                .foregroundColor(LBTheme.textSecondary)

            ZStack {
                Circle()
                    .stroke(LBTheme.surface, lineWidth: 10)
                Circle()
                    .trim(from: 0, to: CGFloat(min(1, max(0, progress))))
                    .stroke(ringColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.4), value: progress)
                VStack(spacing: 6) {
                    Text(formatSeconds(timeLeft))
                        .font(.system(size: 48, weight: .black, design: .monospaced))
                        .foregroundColor(ringColor)
                    Text(phase == .paused ? "PAUSED" : (isBreak ? "BREAK" : "FOCUS"))
                        .font(.caption.weight(.black))
                        .tracking(3)
                        .foregroundColor(ringColor)
                }
            }
            .frame(width: 240, height: 240)

            HStack(spacing: 12) {
                Button {
                    phase = (phase == .running) ? .paused : .running
                } label: {
                    Label(phase == .paused ? "RESUME" : "PAUSE", systemImage: phase == .paused ? "play.fill" : "pause.fill")
                        .font(.subheadline.weight(.black))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .lbCard()
                        .foregroundColor(.white)
                }

                Button {
                    phase = .done
                } label: {
                    Text("FINISH EARLY")
                        .font(.subheadline.weight(.black))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(LBTheme.emerald)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
            }
        }
        .padding(24)
    }

    private var doneView: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 72))
                .foregroundColor(LBTheme.gold)

            Text(chapter != nil ? "CHAPTER COMPLETE!" : (isMental ? "ENLIGHTENMENT ACHIEVED!" : "TASK CLEAR!"))
                .font(.title2.weight(.black))
                .tracking(2)
                .foregroundColor(.white)
                .multilineTextAlignment(.center)

            if isMental && chapter == nil {
                Text("\"\(quote)\"")
                    .font(.footnote.italic())
                    .foregroundColor(LBTheme.cyan)
                    .multilineTextAlignment(.center)
                    .padding(14)
                    .lbCard(border: LBTheme.cyan.opacity(0.35), background: LBTheme.cyan.opacity(0.08))
            }

            Text("+\(xpPreview) XP")
                .font(.system(size: 38, weight: .black))
                .foregroundColor(LBTheme.gold)

            if isMental {
                TextField("Add reflection notes (optional)", text: $eurekaNote, axis: .vertical)
                    .lineLimit(3...5)
                    .padding(14)
                    .background(LBTheme.inputBackground)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(LBTheme.border, lineWidth: 1))
            }

            Button {
                onComplete(eurekaNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : eurekaNote)
                dismiss()
            } label: {
                Text("COLLECT REWARDS")
                    .font(.headline.weight(.black))
                    .tracking(2)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(12)
            }
        }
        .padding(24)
    }

    private func formatSeconds(_ total: Int) -> String {
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

struct ChapterStatusLabel: View {
    @ObservedObject var appModel: LimitBreakAppModel
    var body: some View {
        TimelineView(.periodic(from: Date(), by: 30)) { context in
            let chapter = ChapterJourney.snapshot(state: appModel.state, now: context.date)
            Text(chapter.personalDay > 15 ? "Opening chapter recap available" : "Your day \(max(1, chapter.personalDay)) of 15 · Midnight UTC reset")
                .font(.caption).foregroundColor(LBTheme.textSecondary)
        }
    }
}

struct MasteryGoalView: View {
    let totalXP: Int
    private var beyondTitan: Int { max(0, totalXP - (ProgressionEngine.avatarLevels.last?.xpRequired ?? 0)) }
    private var completed: Int { beyondTitan / 1_000 }
    private var inMilestone: Int { beyondTitan % 1_000 }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Beyond Titan · Mastery \(completed + 1)", systemImage: "sun.max.fill")
                .font(.headline).foregroundColor(EvolutionTier.titan.color)
            Text("\(1_000 - inMilestone) XP to your next mastery milestone").font(.subheadline.weight(.semibold))
            ProgressView(value: Double(inMilestone), total: 1_000).tint(EvolutionTier.titan.color)
            Text("\(completed) mastery milestones earned · \(inMilestone) / 1,000 XP")
                .font(.caption).foregroundColor(LBTheme.textSecondary)
            Text("Continue daily practice, create a fresh task, or build your next training routine. Each 1,000 XP beyond Titan marks another mastery milestone.")
                .font(.footnote).foregroundColor(LBTheme.textSecondary)
        }.padding(20).lbCard(border: EvolutionTier.titan.color.opacity(0.4))
    }
}
