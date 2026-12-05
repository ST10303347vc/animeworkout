import SwiftUI
import LimitBreakCore

struct OnboardingFlowView: View {
    @ObservedObject var appModel: LimitBreakAppModel

    @State private var step: Step = .name
    @State private var displayName = ""
    @State private var selectedSenseiID = "sensei_2"
    @State private var selectedExperience: ExperienceMode = .challenge
    @State private var selectedAppMode: AppMode = .full
    @State private var selectedPillars: [Pillar] = [.physical, .mental]

    private enum Step {
        case name
        case path
        case mode
    }

    var body: some View {
        ZStack {
            LBTheme.background.ignoresSafeArea()
            switch step {
            case .name:
                WelcomeNameView(
                    displayName: $displayName,
                    onContinue: { step = .path }
                )
            case .path:
                ChoosePathView(
                    displayName: displayName,
                    onSelectChallenge: { senseiID in
                        appModel.completeOnboarding(
                            displayName: displayName,
                            senseiID: senseiID,
                            experienceMode: .challenge,
                            appMode: .full,
                            enabledPillars: Pillar.allCases
                        )
                    },
                    onSelectFullApp: { senseiID in
                        selectedSenseiID = senseiID
                        selectedExperience = .tasks
                        step = .mode
                    },
                    onBack: { step = .name }
                )
            case .mode:
                AppModeSelectionView(
                    selectedMode: $selectedAppMode,
                    selectedPillars: $selectedPillars,
                    onConfirm: { pillars in
                        appModel.completeOnboarding(
                            displayName: displayName,
                            senseiID: selectedSenseiID,
                            experienceMode: selectedExperience,
                            appMode: selectedAppMode,
                            enabledPillars: pillars
                        )
                    },
                    onBack: { step = .path }
                )
            }
        }
    }
}

struct WelcomeNameView: View {
    @Binding var displayName: String
    let onContinue: () -> Void
    @FocusState private var focused: Bool
    private var trimmedName: String { displayName.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Image(systemName: "sun.max.fill").font(.system(size: 44)).foregroundColor(LBTheme.cyan)
                    .padding(.top, 40).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Limit Break").font(.largeTitle.weight(.semibold))
                    Text("Build a practice that fits your life.").font(.title3).foregroundColor(LBTheme.textSecondary)
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("What should we call you?").font(.headline)
                    TextField("Your name", text: $displayName)
                        .textInputAutocapitalization(.words).autocorrectionDisabled().focused($focused)
                        .submitLabel(.continue)
                        .onSubmit { if !trimmedName.isEmpty { onContinue() } }
                        .padding(16).background(LBTheme.inputBackground, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(LBTheme.border))
                        .accessibilityIdentifier("warriorNameField")
                    Text("Saved on this device. No account needed.").font(.footnote).foregroundColor(LBTheme.textSecondary)
                }.padding(20).lbCard()
                Button("Continue", action: onContinue)
                    .font(.headline).frame(maxWidth: .infinity).padding(18)
                    .background(trimmedName.isEmpty ? LBTheme.border : LBTheme.cyan, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundColor(LBTheme.background).disabled(trimmedName.isEmpty)
                    .accessibilityIdentifier("continueNameButton")
            }.padding(24).frame(maxWidth: 560).frame(maxWidth: .infinity)
        }.background(LBTheme.background)
    }
}

struct ChoosePathView: View {
    let displayName: String
    let onSelectChallenge: (String) -> Void
    let onSelectFullApp: (String) -> Void
    let onBack: (() -> Void)?
    var existingChapter: ChapterSnapshot? = nil

    private var hasStarted: Bool { existingChapter?.startDayKey != nil }
    private func chapterAction(now: Date) -> String {
        guard let chapter = existingChapter, chapter.startDayKey != nil else { return "Begin my day one" }
        let day = LimitBreakClock.challengeDay(startDayKey: chapter.startDayKey, now: now)
        if day <= 0 { return "Resume my chapter" }
        return day > 15 ? "Revisit my chapter" : "Resume day \(day)"
    }

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 60)) { context in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let onBack { Button(action: onBack) { Label("Back", systemImage: "chevron.left") }.frame(minHeight: 44) }
                    Text("Choose your path").font(.largeTitle.weight(.semibold))
                    HStack(alignment: .bottom, spacing: 16) {
                        Image("avatar-1").resizable().scaledToFit().frame(width: 76, height: 90)
                        Image(systemName: "arrow.right").foregroundColor(LBTheme.cyan).padding(.bottom, 30)
                        Image("avatar-17").resizable().scaledToFit().frame(maxWidth: .infinity).frame(height: 160)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Your character grows from a small beginning to Titan")
                    Label(hasStarted ? (existingChapter?.title ?? ChapterPresentation.title(on: context.date)) : ChapterPresentation.title(on: context.date), systemImage: "sunrise.fill")
                        .font(.headline).foregroundColor(LBTheme.cyan)
                    Text(hasStarted ? "Resume with the quest version that suits you." : "First quest: 1 minute of movement or a restful check-in.")
                        .font(.subheadline).foregroundColor(.white)
                    Text("Miss a day? Continue. XP stays. Resets at midnight UTC.")
                        .font(.footnote).foregroundColor(LBTheme.textSecondary)
                }.padding(22).frame(maxWidth: 560).frame(maxWidth: .infinity)
            }.background(LBTheme.background)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 4) {
                    Button { onSelectChallenge("sensei_2") } label: {
                        Text(chapterAction(now: context.date)).font(.headline).frame(maxWidth: .infinity).padding(16)
                            .background(LBTheme.cyan, in: RoundedRectangle(cornerRadius: 14)).foregroundColor(LBTheme.background)
                    }.accessibilityIdentifier("beginChapterButton")
                    Button("Make my own path") { onSelectFullApp("sensei_2") }
                        .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundColor(LBTheme.cyan)
                        .accessibilityHint("Choose Tasks Only, all four pillars, or a focused pair")
                }.padding(.horizontal, 22).padding(.top, 10).padding(.bottom, 8).background(LBTheme.background)
            }
        }
    }

}

// Seasonal copy changes only in January 2027; personal chapter dates stay independent.
enum ChapterPresentation {
    static func title(on date: Date) -> String {
        ChapterJourney.campaignTitle(startedAt: date)
    }
}

struct AppModeSelectionView: View {
    @Binding var selectedMode: AppMode
    @Binding var selectedPillars: [Pillar]
    let onConfirm: ([Pillar]) -> Void
    let onBack: (() -> Void)?

    private var canContinue: Bool {
        selectedMode != .custom || selectedPillars.count == 2
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                HStack {
                    if let onBack {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left")
                                .font(.title3.weight(.bold))
                                .foregroundColor(.white)
                                .padding(10)
                                .background(LBTheme.surface)
                                .clipShape(Circle())
                        }
                    }
                    Spacer()
                }

                VStack(spacing: 6) {
                    Text("Your ongoing path")
                        .font(.title.weight(.black))
                        .tracking(0)
                        .foregroundColor(.white)
                    Text("Choose which parts of life you want to work on")
                        .font(.subheadline)
                        .foregroundColor(LBTheme.textSecondary)
                }

                VStack(spacing: 14) {
                    modeCard(
                        mode: .full,
                        title: "Balanced · All four pillars",
                        description: "Physical, Mental, Wealth and Vitality, at your own pace.",
                        icon: "sparkles",
                        accent: LBTheme.cyan
                    )
                    modeCard(
                        mode: .tasksOnly,
                        title: "Tasks Only",
                        description: "Physical and Mental tasks and workouts, without a chapter schedule.",
                        icon: "checklist",
                        accent: .white
                    )
                    modeCard(
                        mode: .custom,
                        title: "Focused · Choose two pillars",
                        description: "Pick any two pillars to focus your energy.",
                        icon: "slider.horizontal.3",
                        accent: LBTheme.gold
                    )
                }

                if selectedMode == .custom {
                    VStack(spacing: 12) {
                        Text("SELECT TWO PILLARS (\(selectedPillars.count)/2)")
                            .font(.caption.weight(.black))
                            .tracking(0)
                            .foregroundColor(LBTheme.gold)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(Pillar.allCases) { pillar in
                                let isSelected = selectedPillars.contains(pillar)
                                let isDisabled = !isSelected && selectedPillars.count >= 2
                                Button {
                                    if isSelected {
                                        selectedPillars.removeAll { $0 == pillar }
                                    } else if selectedPillars.count < 2 {
                                        selectedPillars.append(pillar)
                                    }
                                } label: {
                                    VStack(spacing: 8) {
                                        Image(systemName: pillar.symbolName)
                                            .font(.title2)
                                            .foregroundColor(isSelected ? pillar.color : LBTheme.textMuted)
                                        Text(pillar.displayName)
                                            .font(.caption.weight(.black))
                                            .tracking(0)
                                            .foregroundColor(isSelected ? pillar.color : LBTheme.textSecondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 18)
                                    .lbCard(
                                        border: isSelected ? pillar.color : LBTheme.border,
                                        background: isSelected ? pillar.color.opacity(0.18) : LBTheme.surface,
                                        cornerRadius: 12
                                    )
                                    .opacity(isDisabled ? 0.35 : 1.0)
                                }
                                .disabled(isDisabled)
                            }
                        }
                    }
                }

                Button {
                    let finalPillars: [Pillar]
                    switch selectedMode {
                    case .tasksOnly: finalPillars = [.physical, .mental]
                    case .full: finalPillars = Pillar.allCases
                    case .custom: finalPillars = selectedPillars
                    }
                    onConfirm(finalPillars)
                } label: {
                    Text("Continue with this path")
                        .font(.headline.weight(.black))
                        .tracking(0)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(canContinue ? Color.white : LBTheme.border)
                        .foregroundColor(canContinue ? .black : LBTheme.textMuted)
                        .cornerRadius(12)
                }
                .disabled(!canContinue)
                .padding(.top, 8)
            }
            .padding(24)
        }
        .background(LBTheme.background.ignoresSafeArea())
    }

    private func modeCard(mode: AppMode, title: String, description: String, icon: String, accent: Color) -> some View {
        let isSelected = selectedMode == mode
        return Button {
            selectedMode = mode
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 48, height: 48)
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundColor(isSelected ? accent : LBTheme.textMuted)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline.weight(.black))
                        .tracking(0)
                        .foregroundColor(isSelected ? accent : LBTheme.textSecondary)
                    Text(description)
                        .font(.caption)
                        .foregroundColor(LBTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }
            .padding(18)
            .lbCard(
                border: isSelected ? accent : LBTheme.border,
                background: isSelected ? LBTheme.surfaceElevated : LBTheme.surface
            )
        }
    }
}
