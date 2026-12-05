import SwiftUI
import LimitBreakCore

@main
struct LimitBreakNativeApp: App {
    @StateObject private var appModel = LimitBreakAppModel()

    var body: some Scene {
        WindowGroup {
            RootRouterView(appModel: appModel)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootRouterView: View {
    @ObservedObject var appModel: LimitBreakAppModel

    var body: some View {
        ZStack {
            LBTheme.background.ignoresSafeArea()

            Group {
            if let error = appModel.loadError {
                loadErrorView(message: error)
            } else if appModel.profile == nil {
                OnboardingFlowView(appModel: appModel)
            } else if let profile = appModel.profile {
                MainShellView(appModel: appModel, profile: profile)
            }

            }
            .allowsHitTesting(appModel.levelUpQueue.isEmpty)
            .accessibilityHidden(!appModel.levelUpQueue.isEmpty)

            if let nextLevel = appModel.levelUpQueue.first {
                LevelUpOverlay(level: nextLevel, pendingCount: appModel.levelUpQueue.count, startingXP: appModel.levelUpXPReceipts[nextLevel]?.startingXP, endingXP: appModel.levelUpXPReceipts[nextLevel]?.endingXP, isLastAwardThreshold: appModel.levelUpXPReceipts[nextLevel]?.lastLevel == nextLevel, hapticsEnabled: appModel.hapticsEnabled) {
                    appModel.dismissCurrentLevelUp()
                }
                .id(nextLevel)
                .zIndex(50)
            }

            if !appModel.unlockedBannerTitles.isEmpty {
                VStack {
                    HStack(spacing: 10) {
                        Image(systemName: "trophy.fill").foregroundColor(LBTheme.gold)
                        Text("Unlocked: \(appModel.unlockedBannerTitles.joined(separator: ", "))")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.white)
                        Spacer()
                        Button("OK") { appModel.dismissAchievementBanner() }
                            .font(.caption.weight(.black))
                            .foregroundColor(LBTheme.gold)
                    }
                    .padding(14)
                    .lbCard(border: LBTheme.gold)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    Spacer()
                }
                .allowsHitTesting(appModel.levelUpQueue.isEmpty)
                .accessibilityHidden(!appModel.levelUpQueue.isEmpty)
                .zIndex(40)
            }
        }
        .alert("Could not save changes", isPresented: Binding(
            get: { appModel.actionError != nil },
            set: { if !$0 { appModel.actionError = nil } }
        )) {
            Button("OK") { appModel.actionError = nil }
        } message: {
            Text(appModel.actionError ?? "Please try again.")
        }
    }

    private func loadErrorView(message: String) -> some View {
        VStack(spacing: 18) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 44))
                .foregroundColor(LBTheme.gold)
            Text("Data could not be opened")
                .font(.title2.weight(.bold))
                .foregroundColor(.white)
            Text(message)
                .font(.subheadline)
                .foregroundColor(LBTheme.textSecondary)
                .multilineTextAlignment(.center)
            Text("Your saved file has been preserved untouched.")
                .font(.footnote)
                .foregroundColor(LBTheme.textMuted)
            Button("Retry") { appModel.load() }
                .buttonStyle(.borderedProminent)
        }
        .padding(28)
    }
}

struct MainShellView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    let profile: UserProfile

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedModeForEdit: AppMode = .full
    @State private var selectedPillarsForEdit: [Pillar] = Pillar.allCases

    var body: some View {
        Group {
            if #available(iOS 26.0, *), !dynamicTypeSize.isAccessibilitySize {
                ZStack {
                    NavigationStack { TodayView(appModel: appModel) }.shellPageVisibility(appModel.activeShellPage == .hub)
                    NavigationStack { TaskLibraryView(appModel: appModel) }.shellPageVisibility(appModel.activeShellPage == .tabs)
                    NavigationStack { ProgressOverviewView(appModel: appModel) }.shellPageVisibility(appModel.activeShellPage == .progress)
                    NavigationStack { ProfileView(appModel: appModel) { appModel.activeShellPage = .hub } }.shellPageVisibility(appModel.activeShellPage == .profile)
                }
            } else {
        TabView(selection: $appModel.activeShellPage) {
            NavigationStack { TodayView(appModel: appModel) }
                .tag(ShellPage.hub)
                .tabItem { Label("Today", systemImage: "sun.max") }
            NavigationStack { TaskLibraryView(appModel: appModel) }
                .tag(ShellPage.tabs)
                .tabItem { Label("Tasks", systemImage: "checklist") }
            NavigationStack { ProgressOverviewView(appModel: appModel) }
                .tag(ShellPage.progress)
                .tabItem { Label("Progress", systemImage: "chart.xyaxis.line") }
            NavigationStack {
                ProfileView(appModel: appModel) { appModel.activeShellPage = .hub }
            }
                .tag(ShellPage.profile)
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
            }
        }
        .allowsHitTesting(!appModel.workoutOpen || appModel.workoutMinimized)
        .accessibilityHidden(appModel.workoutOpen && !appModel.workoutMinimized)
        .overlay {
            if appModel.workoutOpen {
                WorkoutSessionView(appModel: appModel, onClose: { appModel.workoutOpen = false }, onMinimize: { appModel.workoutMinimized = true }, isPaused: appModel.workoutMinimized)
                    .opacity(appModel.workoutMinimized ? 0 : 1)
                    .allowsHitTesting(!appModel.workoutMinimized)
                    .accessibilityHidden(appModel.workoutMinimized)
            }
        }
        .modifier(ShellNavigationStyle(appModel: appModel, useGroupedBar: !dynamicTypeSize.isAccessibilitySize))
        .tint(LBTheme.cyan)
        .sheet(isPresented: $appModel.showingPathPicker) {
            ChoosePathView(
                displayName: profile.displayName,
                onSelectChallenge: { senseiID in
                    appModel.updateProfile(senseiID: senseiID, experienceMode: .challenge, appMode: .full, enabledPillars: Pillar.allCases, prefersGentleQuests: profile.challengeStartDayKey == nil ? true : nil)
                    appModel.showingPathPicker = false
                    appModel.activeShellPage = .hub
                },
                onSelectFullApp: { senseiID in
                    appModel.updateProfile(senseiID: senseiID, experienceMode: .tasks)
                    appModel.showingPathPicker = false
                    selectedModeForEdit = profile.appMode
                    selectedPillarsForEdit = profile.enabledPillars
                    appModel.showingModePicker = true
                },
                onBack: { appModel.showingPathPicker = false },
                existingChapter: ChapterJourney.snapshot(state: appModel.state)
            )
        }
        .sheet(isPresented: $appModel.showingModePicker) {
            AppModeSelectionView(
                selectedMode: $selectedModeForEdit,
                selectedPillars: $selectedPillarsForEdit,
                onConfirm: { pillars in
                    appModel.updateProfile(experienceMode: .tasks, appMode: selectedModeForEdit, enabledPillars: pillars)
                    appModel.showingModePicker = false
                    appModel.activeShellPage = .tabs
                },
                onBack: { appModel.showingModePicker = false }
            )
        }
        .onChange(of: appModel.showingModePicker) { isShowing in
            if isShowing {
                selectedModeForEdit = profile.appMode
                selectedPillarsForEdit = profile.enabledPillars
            }
        }
    }

}

private extension View {
    func shellPageVisibility(_ visible: Bool) -> some View {
        self.opacity(visible ? 1 : 0).allowsHitTesting(visible).accessibilityHidden(!visible)
            .toolbar(visible ? .visible : .hidden, for: .navigationBar)
            .zIndex(visible ? 1 : 0)
    }
}

private struct ShellNavigationStyle: ViewModifier {
    @ObservedObject var appModel: LimitBreakAppModel
    let useGroupedBar: Bool
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), useGroupedBar {
            content.toolbar(.hidden, for: .tabBar)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    HStack(spacing: 16) {
                        HStack(spacing: 3) {
                            navButton("Today", symbol: "sun.max", page: .hub)
                            navButton("Tasks", symbol: "checklist", page: .tabs)
                            navButton("Progress", symbol: "chart.xyaxis.line", page: .progress)
                        }.padding(5).glassEffect(in: .capsule)
                        Spacer(minLength: 0)
                        navButton("Profile", symbol: "person.crop.circle", page: .profile)
                            .padding(5).glassEffect(in: .capsule)
                    }.padding(.horizontal, 18).padding(.bottom, 8)
                    .opacity(appModel.workoutOpen && !appModel.workoutMinimized ? 0 : 1)
                    .allowsHitTesting(!appModel.workoutOpen || appModel.workoutMinimized)
                    .accessibilityHidden(appModel.workoutOpen && !appModel.workoutMinimized)
                }
        } else { content }
    }
    private func navButton(_ title: String, symbol: String, page: ShellPage) -> some View {
        Button {
            LBHaptics.selection(enabled: appModel.hapticsEnabled)
            appModel.activeShellPage = page
        } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 20, weight: .medium))
                Text(title).font(.caption2.weight(.medium))
            }.frame(minWidth: 52, minHeight: 48).padding(.horizontal, 6)
                .foregroundColor(appModel.activeShellPage == page ? LBTheme.cyan : LBTheme.textSecondary)
                .background(appModel.activeShellPage == page ? LBTheme.cyan.opacity(0.12) : .clear, in: Capsule())
        }
        .accessibilityAddTraits(appModel.activeShellPage == page ? [.isSelected] : [])
    }
}

// Screen composition stays separate from reward and persistence rules.
struct TodayView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var refreshStart = Date()
    @AppStorage("todayTaskIDs") private var selectedTaskIDs = ""
    @State private var choosingTasks = false
    @State private var addingTask = false
    @State private var completedExpanded = false
    @State private var timerTask: QuestTask?

    private var visibleTasks: [QuestTask] {
        appModel.state.tasks.filter { task in
            !ReadingArchive.contains(task) && task.chapters.isEmpty &&
            (task.scope.pillar == nil || appModel.profile?.enabledPillars.contains(task.scope.pillar!) == true)
        }
    }
    private var chosenTasks: [QuestTask] {
        visibleTasks.filter { selectedTaskIDs.split(separator: "|").contains(Substring($0.id)) }
    }
    var body: some View {
        TimelineView(.periodic(from: refreshStart, by: 30)) { context in
        let now = context.date
        let chapter = ChapterJourney.snapshot(state: appModel.state, now: now)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(now, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                        .font(.subheadline).foregroundColor(LBTheme.textSecondary)
                    Text(appModel.profile.map { "Hello, \($0.displayName)." } ?? "Today")
                        .font(.largeTitle.weight(.semibold))
                }
                if let profile = appModel.profile {
                    if profile.experienceMode == .challenge {
                        let day = chapter.personalDay
                        let done = LimitBreakCatalog.coreQuests.filter { appModel.isCoreQuestCompletedToday(questID: $0.id, now: now) }.count
                        HStack {
                            Text(day > 15 ? "Your next chapter" : "Your day \(max(1, day)) of 15")
                            Spacer()
                            Text("\(done) of \(LimitBreakCatalog.coreQuests.count) daily actions")
                        }.font(.subheadline).foregroundColor(LBTheme.textSecondary)
                    }
                    CompactXPView(profile: profile)
                    if profile.experienceMode == .challenge && chapter.personalDay >= 15 {
                        NavigationLink { ChapterRecapView(appModel: appModel) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(chapter.personalDay > 15 ? "Your first 15 days" : "Your chapter so far").font(.headline)
                                Text("\(chapter.completedQuestCount) daily quests · \(chapter.earnedQuestXP) daily quest XP").font(.subheadline).foregroundColor(LBTheme.textSecondary)
                                Text(chapter.personalDay > 15 ? "View recap and choose what comes next" : "Day 15 is still in progress. View your recap so far.").font(.caption).foregroundColor(LBTheme.cyan)
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(20).lbCard()
                        }.foregroundColor(.white)
                    }
                    if appModel.workoutOpen || (profile.experienceMode != .challenge && profile.enabledPillars.contains(.physical)) {
                        Button { appModel.workoutOpen = true; appModel.workoutMinimized = false } label: {
                            HStack(spacing: 16) {
                                Image(systemName: "figure.strengthtraining.traditional").font(.title)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(appModel.workoutOpen ? "Resume workout" : "Start a workout").font(.headline)
                                    Text(appModel.workoutOpen ? "Your session is paused" : "Choose your routine and begin").font(.caption).foregroundColor(LBTheme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }.padding(20).lbCard(border: LBTheme.cyan.opacity(0.35))
                        }.foregroundColor(LBTheme.cyan)
                    }
                    if profile.experienceMode == .challenge {
                        GentleQuestPreferenceView(appModel: appModel, compact: true)
                        sectionTitle("Daily quests")
                        ForEach(LimitBreakCatalog.coreQuests.filter { !appModel.isCoreQuestCompletedToday(questID: $0.id, now: now) }) { quest in
                            ChapterDailyQuestRow(appModel: appModel, quest: quest, now: now, showAlternative: false)
                        }
                        sectionTitle("Your next steps")
                        ForEach(Pillar.allCases) { pillar in
                            let index = profile.progress(for: pillar)
                            if let description = LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: index, gentle: profile.usesGentleQuests) {
                                VStack(alignment: .leading, spacing: 8) {
                                    actionRow(title: description, detail: "\(pillar.displayName) · Step \(index + 1) of 15 · +50 XP", symbol: "circle") {
                                        appModel.completeMainTask(pillar: pillar)
                                    }
                                }
                            }
                        }
                    }
                    if profile.experienceMode != .challenge {
                        HStack {
                            sectionTitle("Your focus")
                            Spacer()
                            Button("Choose") { choosingTasks = true }.font(.subheadline)
                            Button { addingTask = true } label: { Image(systemName: "plus").frame(width: 44, height: 44) }.accessibilityLabel("Add a task to Today")
                        }
                        if chosenTasks.filter({ !$0.isCompleted }).isEmpty {
                            Text("Choose the tasks you want to focus on today. Your tasks stay undated.")
                                .font(.subheadline).foregroundColor(LBTheme.textSecondary)
                        }
                        ForEach(chosenTasks.filter { !$0.isCompleted }) { task in
                            HStack(spacing: 12) {
                                Button { appModel.completeTask(id: task.id) } label: {
                                    Image(systemName: "circle").font(.title2).frame(width: 44, height: 44)
                                }.accessibilityLabel("Complete \(task.title)")
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(task.title).font(.headline)
                                    Text("\(task.scope.displayName) · +\(task.xpReward) XP").font(.caption).foregroundColor(LBTheme.textSecondary)
                                }
                                Spacer()
                                Button { timerTask = task } label: { Image(systemName: "timer").frame(width: 44, height: 44) }
                                    .accessibilityLabel("Focus on \(task.title)")
                            }.padding(10).lbCard()
                        }
                    }
                    ForEach(appModel.state.habits.filter { habit in
                        profile.enabledPillars.contains(habit.scope.pillar ?? .vitality) &&
                        habit.lastAction(on: LimitBreakClock.dayKey(for: now)) == nil
                    }) { habit in
                        actionRow(title: habit.title, detail: "\(habit.kind == .quit ? "Quit streak" : "Daily habit") · \(habit.streak) \(habit.streak == 1 ? "day" : "days") · +\(habit.nextReward(on: LimitBreakClock.dayKey(for: now))) XP", symbol: "circle") {
                            appModel.completeHabit(id: habit.id)
                        }
                    }
                    DisclosureGroup("Completed today", isExpanded: $completedExpanded) {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(visibleTasks.filter { $0.completedAt.map { LimitBreakClock.dayKey(for: $0) == LimitBreakClock.dayKey(for: now) } == true }) { task in
                                Label(task.title, systemImage: "checkmark.circle.fill")
                            }
                            ForEach(appModel.state.habits.filter { $0.lastAction(on: LimitBreakClock.dayKey(for: now))?.status == .completed }) { habit in
                                Label(habit.title, systemImage: "checkmark.circle.fill")
                            }
                            if profile.experienceMode == .challenge {
                                ForEach(LimitBreakCatalog.coreQuests.filter { appModel.isCoreQuestCompletedToday(questID: $0.id, now: now) }) { quest in
                                    Label(LimitBreakCatalog.questDescription(quest, gentle: profile.usesGentleQuests), systemImage: "checkmark.circle.fill")
                                }
                            }
                        }.foregroundColor(LBTheme.textSecondary).padding(.top, 12)
                    }.font(.subheadline)
                }
            }.padding(22)
        }
        .background(LBTheme.background)
        .onChange(of: scenePhase) { phase in if phase == .active { refreshStart = Date() } }
        .navigationTitle("Today").navigationBarTitleDisplayMode(.inline)
        .sheet(item: $timerTask) { task in
            TaskTimerSheet(task: task, chapter: nil) { appModel.completeTask(id: task.id, notes: $0) }
        }
        .sheet(isPresented: $addingTask) {
            AddEditQuestSheet(appModel: appModel, defaultScope: .general, existingTask: nil) { id in
                var ids = Set(selectedTaskIDs.split(separator: "|").map(String.init))
                ids.insert(id)
                selectedTaskIDs = ids.sorted().joined(separator: "|")
            }
        }
        .sheet(isPresented: $choosingTasks) {
            NavigationStack {
                List(visibleTasks.filter { !$0.isCompleted }) { task in
                    Toggle(task.title, isOn: Binding(get: {
                        selectedTaskIDs.split(separator: "|").contains(Substring(task.id))
                    }, set: { selected in
                        var ids = Set(selectedTaskIDs.split(separator: "|").map(String.init))
                        if selected { ids.insert(task.id) } else { ids.remove(task.id) }
                        selectedTaskIDs = ids.sorted().joined(separator: "|")
                    }))
                }
                .navigationTitle("Choose today's focus")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { choosingTasks = false } } }
            }.tint(LBTheme.cyan)
        }
        }
    }
}

struct CompactXPView: View {
    let profile: UserProfile
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var previousXP: Int?
    @State private var gainedXP = 0

    private var progress: AvatarLevelProgress { ProgressionEngine.avatarLevelProgress(totalXP: profile.globalXP) }
    private var tier: EvolutionTier { EvolutionTier.at(level: progress.currentLevel) }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center) { levelLabel; Spacer(minLength: 12); gainLabel }
                VStack(alignment: .leading, spacing: 8) { levelLabel; gainLabel }
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(LBTheme.deepBackground)
                    Capsule()
                        .fill(LinearGradient(colors: [tier.color.opacity(0.65), tier.color, .white.opacity(0.9)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(0, geometry.size.width * progress.progressPercent / 100))
                        .shadow(color: tier.color.opacity(gainedXP > 0 ? 0.65 : 0.2), radius: gainedXP > 0 ? 12 : 4)
                        .animation(reduceMotion ? nil : .spring(response: 0.65, dampingFraction: 0.8), value: progress.progressPercent)
                    HStack(spacing: 0) {
                        ForEach(0..<4) { _ in
                            Spacer(minLength: 0)
                            Rectangle().fill(LBTheme.background.opacity(0.8)).frame(width: 2)
                        }
                    }.padding(.trailing, -2)
                }.clipShape(Capsule())
            }.frame(height: 20)
            VStack(alignment: .leading, spacing: 5) {
                Text(progress.isMaxLevel ? "Maximum evolution reached" : "\(max(0, progress.xpToNextLevel - progress.xpInLevel)) XP to Level \(progress.nextLevel ?? progress.currentLevel)")
                    .font(.subheadline.weight(.semibold)).foregroundColor(.white)
                Text(progress.isMaxLevel ? "\(profile.globalXP) total XP earned" : "\(progress.xpInLevel) / \(progress.xpToNextLevel) XP in this level · \(Int(progress.progressPercent))%")
                    .font(.caption).foregroundColor(LBTheme.textSecondary)
            }
        }
        .padding(20)
        .background(LinearGradient(colors: [LBTheme.surface, LBTheme.surfaceElevated], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(LinearGradient(colors: [tier.color.opacity(0.5), LBTheme.border], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
        .shadow(color: .black.opacity(0.35), radius: 16, x: 0, y: 8)
        .onAppear { previousXP = profile.globalXP }
        .onChange(of: profile.globalXP) { newXP in
            gainedXP = max(0, newXP - (previousXP ?? newXP))
            previousXP = newXP
        }
        .task(id: profile.globalXP) {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard !Task.isCancelled else { return }
            if reduceMotion { gainedXP = 0 } else { withAnimation(.easeOut(duration: 0.25)) { gainedXP = 0 } }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(tier.title), level \(progress.currentLevel). \(progress.isMaxLevel ? "Maximum evolution reached" : "\(max(0, progress.xpToNextLevel - progress.xpInLevel)) XP remaining to next level"). \(gainedXP > 0 ? "Gained \(gainedXP) XP." : "")")
    }
    private var levelLabel: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(progress.currentLevel)").font(.system(size: dynamicTypeSize.isAccessibilitySize ? 40 : 44, weight: .bold, design: .rounded)).monospacedDigit()
            VStack(alignment: .leading, spacing: 3) {
                Text(tier.title).font(.title3.weight(.semibold)).foregroundColor(tier.color)
                Text("Current level").font(.caption).foregroundColor(LBTheme.textSecondary)
            }
        }
    }
    private var gainLabel: some View {
        Text(gainedXP > 0 ? "+\(gainedXP) XP" : "Experience")
            .font(.caption.weight(.semibold)).foregroundColor(gainedXP > 0 ? LBTheme.background : LBTheme.textSecondary)
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(gainedXP > 0 ? tier.color : LBTheme.deepBackground, in: Capsule())
            .scaleEffect(reduceMotion || gainedXP == 0 ? 1 : 1.06)
            .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.55), value: gainedXP)
    }
}

struct TaskLibraryView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    @State private var scope: TaskScope = .general
    @State private var adding = false
    @State private var editing: QuestTask?
    @State private var pendingDelete: QuestTask?
    @State private var showCompleted = false
    @State private var search = ""
    private var tasks: [QuestTask] {
        appModel.state.tasks.filter {
            (scope == .general || $0.scope == scope) && $0.chapters.isEmpty &&
            ($0.scope.pillar == nil || appModel.profile?.enabledPillars.contains($0.scope.pillar!) == true) &&
            (search.isEmpty || $0.title.localizedCaseInsensitiveContains(search))
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if appModel.profile?.experienceMode == .challenge {
                    NavigationLink { DailyChallengesView(appModel: appModel) } label: { libraryLink("Daily challenge", detail: "Your repeatable daily actions", symbol: "sun.max") }
                    NavigationLink { MainTasksView(appModel: appModel) } label: { libraryLink("Challenge sequence", detail: "15 steps across four pillars", symbol: "point.topleft.down.to.point.bottomright.curvepath") }
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            filterButton("All", value: .general)
                            ForEach(appModel.profile?.enabledPillars ?? []) { pillar in
                                filterButton(pillar.displayName, value: TaskScope(rawValue: pillar.rawValue) ?? .general)
                            }
                        }
                    }
                    ForEach(tasks.filter { !$0.isCompleted }) { task in
                        HStack(spacing: 8) {
                            Button { appModel.completeTask(id: task.id) } label: { Image(systemName: "circle").frame(width: 44, height: 44) }.accessibilityLabel("Complete \(task.title)")
                            Button { editing = task } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(task.title).font(.headline).foregroundColor(.white)
                                    Text("\(task.scope.displayName) · +\(task.xpReward) XP").font(.caption).foregroundColor(LBTheme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption)
                            }
                            }
                            Button(role: .destructive) { pendingDelete = task } label: { Image(systemName: "trash").frame(width: 44, height: 44) }.accessibilityLabel("Delete \(task.title)")
                        }.padding(12).lbCard()
                    }
                    if tasks.isEmpty { Text("Add your first task to get started.").foregroundColor(LBTheme.textSecondary).padding(.vertical, 20) }
                    DisclosureGroup("Completed (\(tasks.filter(\.isCompleted).count))", isExpanded: $showCompleted) {
                        ForEach(tasks.filter(\.isCompleted)) { task in
                            HStack { Text(task.title); Spacer(); Button("Reopen") { appModel.reopenTask(id: task.id) } }.padding(.vertical, 8)
                        }
                    }
                    if appModel.profile?.enabledPillars.contains(.physical) == true {
                        NavigationLink { PhysicalPillarView(appModel: appModel) } label: { libraryLink("Workouts", detail: "Routines, training and history", symbol: "dumbbell") }
                    }
                    if appModel.profile?.enabledPillars.contains(.mental) == true {
                        NavigationLink { MentalPillarView(appModel: appModel) } label: { libraryLink("Learning projects", detail: "Tasks with chapters and focus timers", symbol: "brain.head.profile") }
                    }
                    if appModel.profile?.enabledPillars.contains(.vitality) == true {
                        NavigationLink { VitalityPillarView(appModel: appModel) } label: { libraryLink("Daily habits", detail: "Build a steady rhythm", symbol: "leaf") }
                    }
                }
            }.padding(22)
        }
        .background(LBTheme.background)
        .navigationTitle("Tasks")
        .searchable(text: $search, prompt: "Find a task")
        .toolbar { if appModel.profile?.experienceMode != .challenge { ToolbarItem(placement: .primaryAction) { Button { adding = true } label: { Image(systemName: "plus") }.accessibilityLabel("New task") } } }
        .alert("Delete task?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })) {
            Button("Delete", role: .destructive) {
                if let task = pendingDelete { appModel.deleteTask(id: task.id) }
                pendingDelete = nil
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        } message: { Text("This removes \(pendingDelete?.title ?? "this task") from your tasks.") }
        .sheet(isPresented: $adding) { AddEditQuestSheet(appModel: appModel, defaultScope: scope, existingTask: nil) }
        .sheet(item: $editing) { AddEditQuestSheet(appModel: appModel, defaultScope: $0.scope, existingTask: $0) }
    }
    private func filterButton(_ title: String, value: TaskScope) -> some View {
        Button { scope = value } label: {
            Text(title).font(.subheadline.weight(.medium)).padding(.horizontal, 10).padding(.vertical, 10)
                .background(scope == value ? LBTheme.cyan : LBTheme.surface)
                .foregroundColor(scope == value ? LBTheme.background : LBTheme.textSecondary).clipShape(Capsule())
        }
    }
}

struct ProgressOverviewView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    var body: some View {
        ScrollView {
            if let profile = appModel.profile {
                let progress = ProgressionEngine.avatarLevelProgress(totalXP: profile.globalXP)
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Your evolution").font(.largeTitle.weight(.semibold))
                            Label("\(profile.currentStreak) \(profile.currentStreak == 1 ? "day" : "days")", systemImage: "flame").font(.subheadline).foregroundColor(LBTheme.cyan)
                        }
                        Spacer()
                    }
                    CompactXPView(profile: profile)
                    Image(progress.currentAssetName).resizable().scaledToFit().frame(maxWidth: .infinity).frame(height: 360)
                        .accessibilityLabel("Current character, \(EvolutionTier.at(level: progress.currentLevel).title), level \(progress.currentLevel)")
                    if progress.isMaxLevel { MasteryGoalView(totalXP: profile.globalXP) }
                    if let next = progress.nextLevel {
                        HStack(spacing: 16) {
                            if let asset = progress.nextAssetName { Image(asset).resizable().scaledToFit().frame(width: 76, height: 90) }
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Next unlock · Level \(next)").font(.headline)
                                Text("\(max(0, progress.xpToNextLevel - progress.xpInLevel)) XP to your next evolution").font(.subheadline).foregroundColor(LBTheme.textSecondary)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(16).lbCard()
                    }
                    if profile.challengeStartDayKey != nil {
                        NavigationLink { ChapterRecapView(appModel: appModel) } label: {
                            libraryLink("Chapter recap", detail: "Your personal first 15 days", symbol: "calendar.badge.checkmark")
                        }
                    }
                    NavigationLink { EvolutionTimelineView(currentLevel: progress.currentLevel) } label: { libraryLink("Evolution timeline", detail: "Explore every stage", symbol: "sparkles") }
                    NavigationLink { HubView(appModel: appModel) { appModel.activeShellPage = .profile } } label: { libraryLink("Rank and stats", detail: "Your skills and pillar progress", symbol: "chart.bar") }
                    NavigationLink {
                        List {
                            Section("Current streak") {
                                Label("\(profile.currentStreak) \(profile.currentStreak == 1 ? "day" : "days")", systemImage: "flame")
                            }
                            ForEach(appModel.state.habits) { habit in
                                Section(habit.title) {
                                    if habit.history.isEmpty { Text("No check-ins yet").foregroundColor(.secondary) }
                                    ForEach(Array(habit.history.suffix(30).reversed().enumerated()), id: \.offset) { _, record in
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(record.dayKey)
                                                Text(record.status == .completed ? "Checked in · \(record.streakAfter)-day streak" : "Slipped · streak reset").font(.caption).foregroundColor(.secondary)
                                            }
                                            Spacer()
                                            Text("+\(record.earnedXP) XP").font(.caption)
                                        }
                                    }
                                }
                            }
                        }.navigationTitle("Streak history")
                    } label: { libraryLink("Streak history", detail: "Daily check-ins and streaks", symbol: "flame") }
                    NavigationLink { AchievementListView(appModel: appModel) } label: { libraryLink("Achievements", detail: "\(profile.unlockedAchievements.count) unlocked", symbol: "medal") }
                    NavigationLink {
                        List(appModel.state.battleLog) { entry in
                            VStack(alignment: .leading, spacing: 5) {
                                Text(entry.workoutName)
                                Text("\(entry.date.formatted(date: .abbreviated, time: .shortened)) · +\(entry.xpEarned) XP").font(.caption).foregroundColor(.secondary)
                            }
                        }.navigationTitle("Workout log")
                    } label: { libraryLink("Workout log", detail: "Your completed training", symbol: "clock.arrow.circlepath") }
                }.padding(22)
            }
        }.background(LBTheme.background).navigationTitle("Progress").navigationBarTitleDisplayMode(.inline)
    }
}

struct EvolutionTimelineView: View {
    let currentLevel: Int
    @State private var replayLevel: AvatarLevelInfo?
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 16) {
                ForEach(EvolutionTier.allCases, id: \.rawValue) { tier in
                    HStack(spacing: 14) {
                        Image(systemName: currentLevel >= tier.firstLevel ? "checkmark.seal.fill" : "lock.fill").foregroundColor(currentLevel >= tier.firstLevel ? tier.color : LBTheme.textMuted)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tier.title).font(.headline)
                            Text("Levels \(tier.firstLevel)–\(tier.lastLevel)").font(.caption).foregroundColor(LBTheme.textSecondary)
                        }
                        Spacer()
                        Text(currentLevel >= tier.firstLevel ? "Earned" : "Locked").font(.caption.weight(.semibold)).foregroundColor(currentLevel >= tier.firstLevel ? tier.color : LBTheme.textMuted)
                    }.padding(18).lbCard(border: tier.color.opacity(currentLevel >= tier.firstLevel ? 0.5 : 0.15))
                }
                }
                LazyVStack(spacing: 16) {
                ForEach(ProgressionEngine.avatarLevels) { level in
                    let earned = currentLevel >= level.level
                    let tier = EvolutionTier.at(level: level.level)
                    Button { replayLevel = level } label: {
                        HStack(spacing: 16) {
                            Image(level.assetName)
                                .renderingMode(earned ? .original : .template)
                                .resizable().scaledToFit()
                                .foregroundColor(LBTheme.textMuted.opacity(0.3))
                                .frame(width: 86, height: 112)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 7) {
                                Text("\(tier.title) · Level \(level.level)")
                                    .font(.caption.weight(.semibold)).foregroundColor(tier.color)
                                Text(earned ? EvolutionCollectible.name(for: level.level) : "Signature gear locked")
                                    .font(.headline).foregroundColor(.white)
                                Label(earned ? "Collected · Replay evolution" : "Unlock at \(level.xpRequired) total XP", systemImage: earned ? "play.circle" : "lock.fill")
                                    .font(.caption).foregroundColor(LBTheme.textSecondary)
                            }
                            Spacer(minLength: 0)
                        }.multilineTextAlignment(.leading).padding(16)
                            .lbCard(border: earned ? tier.color.opacity(0.4) : LBTheme.border)
                    }
                    .buttonStyle(.plain)
                    .disabled(!earned)
                    .accessibilityLabel(earned ? "Level \(level.level), \(EvolutionCollectible.name(for: level.level)), \(tier.title) title. Replay evolution." : "Level \(level.level), locked. Requires \(level.xpRequired) total XP.")
                }
                }
            }.padding(22)
        }.background(LBTheme.background).navigationTitle("Evolution timeline")
        .fullScreenCover(item: $replayLevel) { selected in
            LevelUpOverlay(level: selected.level, isReplay: true) { replayLevel = nil }
        }
    }
}

struct AchievementListView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    var body: some View {
        List(LimitBreakCatalog.achievements) { achievement in
            let unlocked = appModel.profile?.unlockedAchievements.contains(achievement.id) == true
            Label {
                VStack(alignment: .leading, spacing: 5) {
                    Text(achievement.title)
                    Text(achievement.description).font(.caption).foregroundColor(.secondary)
                }
            } icon: { Image(systemName: unlocked ? "checkmark.seal.fill" : "lock").foregroundColor(unlocked ? LBTheme.cyan : LBTheme.textMuted) }
        }.navigationTitle("Achievements")
    }
}

private func sectionTitle(_ title: String) -> some View {
    Text(title).font(.headline).foregroundColor(LBTheme.textPrimary)
}
private func actionRow(title: String, detail: String, symbol: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.title2).foregroundColor(LBTheme.cyan).frame(minWidth: 30, minHeight: 44)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.subheadline.weight(.medium)).foregroundColor(.white)
                Text(detail).font(.caption).foregroundColor(LBTheme.textSecondary)
            }
            Spacer(minLength: 0)
        }.multilineTextAlignment(.leading).padding(14).lbCard()
    }
}
private func libraryLink(_ title: String, detail: String, symbol: String) -> some View {
    HStack(spacing: 14) {
        Image(systemName: symbol).foregroundColor(LBTheme.cyan).frame(width: 28)
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.headline).foregroundColor(.white)
            Text(detail).font(.caption).foregroundColor(LBTheme.textSecondary)
        }
        Spacer()
        Image(systemName: "chevron.right").font(.caption).foregroundColor(LBTheme.textMuted)
    }.padding(18).lbCard()
}
