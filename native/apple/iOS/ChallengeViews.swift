import SwiftUI
import LimitBreakCore

struct ChallengeHubView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    let onProfileTap: () -> Void
    var body: some View { TodayView(appModel: appModel) }
}

struct DailyChallengesView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var isAddingHabit = false
    @State private var newHabitTitle = ""
    @State private var refreshedAt = Date()

    private var quitHabits: [TrackedHabit] {
        appModel.state.habits.filter { $0.kind == .quit }
    }

    var body: some View {
        TimelineView(.periodic(from: refreshedAt, by: 30)) { context in
            let now = context.date
            let todayKey = LimitBreakClock.dayKey(for: now)

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Daily tasks")
                            .font(.title.weight(.black))
                            .tracking(0)
                            .foregroundColor(.white)
                        Text("Daily quests and optional quit-habit check-ins")
                            .font(.caption)
                            .foregroundColor(LBTheme.textSecondary)
                    }

                    // 4 Core Quests
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Daily chapter quests")
                            .font(.caption.weight(.bold))
                            .tracking(0)
                            .foregroundColor(LBTheme.textSecondary)

                        GentleQuestPreferenceView(appModel: appModel)
                        Text("Daily quests refresh at midnight UTC. Missed days stay blank. You can continue with today's quests and keep your earned XP.")
                            .font(.caption).foregroundColor(LBTheme.textSecondary)
                        ForEach(LimitBreakCatalog.coreQuests) { quest in
                            ChapterDailyQuestRow(appModel: appModel, quest: quest, now: now)
                        }
                    }

                    // Quit Habit Streak Tracker
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Quitting a habit (streak tracker)")
                            .font(.caption.weight(.bold))
                            .tracking(0)
                            .foregroundColor(LBTheme.textSecondary)
                        Text("Add up to 2 habits to avoid. Checking off builds a streak bonus; slipping up resets your streak to 0.")
                            .font(.caption)
                            .foregroundColor(LBTheme.textMuted)

                        ForEach(quitHabits) { habit in
                            let todayAction = habit.lastAction(on: todayKey)
                            let nextXP = habit.nextReward(on: todayKey)

                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(habit.title)
                                            .font(.headline.weight(.bold))
                                            .foregroundColor(.white)
                                        Text("\(habit.streak) Day Streak")
                                            .font(.caption.weight(.bold))
                                            .foregroundColor(LBTheme.gold)
                                        Text(todayAction != nil ? "Acted today! Come back tomorrow." : "Avoid today for +\(nextXP) XP")
                                            .font(.caption.weight(.semibold))
                                            .foregroundColor(Color(hex: "#f4d03f"))
                                    }
                                    Spacer()
                                    Button {
                                        appModel.deleteHabit(id: habit.id)
                                    } label: {
                                        Image(systemName: "trash").foregroundColor(LBTheme.textMuted)
                                    }
                                }

                                if let todayAction {
                                    HStack(spacing: 8) {
                                        Image(systemName: todayAction.status == .completed ? "checkmark.circle.fill" : "xmark.circle.fill")
                                            .foregroundColor(todayAction.status == .completed ? LBTheme.emerald : LBTheme.crimson)
                                        Text(todayAction.status == .completed ? "Avoided today" : "Slipped up today")
                                            .font(.caption.weight(.bold))
                                            .foregroundColor(LBTheme.textSecondary)
                                    }
                                } else {
                                    HStack(spacing: 10) {
                                        Button {
                                            appModel.completeHabit(id: habit.id)
                                        } label: {
                                            Label("I AVOIDED IT", systemImage: "shield.checkmark.fill")
                                                .font(.caption.weight(.black))
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 10)
                                                .background(LBTheme.emerald)
                                                .foregroundColor(.black)
                                                .cornerRadius(8)
                                        }

                                        Button {
                                            appModel.failHabit(id: habit.id)
                                        } label: {
                                            Label("I SLIPPED UP", systemImage: "xmark.circle.fill")
                                                .font(.caption.weight(.black))
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 10)
                                                .background(LBTheme.crimson)
                                                .foregroundColor(.white)
                                                .cornerRadius(8)
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .lbCard()
                        }

                        if quitHabits.count < 2 && !isAddingHabit {
                            Button {
                                isAddingHabit = true
                            } label: {
                                Label(quitHabits.isEmpty ? "ADD HABIT TO QUIT" : "ADD ANOTHER HABIT", systemImage: "plus")
                                    .font(.caption.weight(.black))
                                    .tracking(1.2)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color(hex: "#f4d03f"))
                                    .foregroundColor(.black)
                                    .cornerRadius(12)
                            }
                        }

                        if isAddingHabit && quitHabits.count < 2 {
                            VStack(spacing: 12) {
                                TextField("I will not...", text: $newHabitTitle)
                                    .padding(12)
                                    .background(LBTheme.inputBackground)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(LBTheme.border, lineWidth: 1))

                                HStack(spacing: 10) {
                                    Button {
                                        if appModel.addHabit(title: newHabitTitle, scope: .general, kind: .quit, difficulty: 10) {
                                            newHabitTitle = ""
                                            isAddingHabit = false
                                        }
                                    } label: {
                                        Text("Start tracking")
                                            .font(.caption.weight(.black))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(Color(hex: "#f4d03f"))
                                            .foregroundColor(.black)
                                            .cornerRadius(10)
                                    }
                                    .disabled(newHabitTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                                    Button {
                                        newHabitTitle = ""
                                        isAddingHabit = false
                                    } label: {
                                        Text("Cancel")
                                            .font(.caption.weight(.black))
                                            .padding(.horizontal, 18)
                                            .padding(.vertical, 12)
                                            .background(LBTheme.border)
                                            .foregroundColor(.white)
                                            .cornerRadius(10)
                                    }
                                }
                            }
                            .padding(16)
                            .lbCard()
                        }
                    }
                }
                .padding(20)
            }
            .background(LBTheme.background.ignoresSafeArea())
        }
        .onChange(of: scenePhase) { phase in if phase == .active { refreshedAt = Date() } }
    }
}

/// Saved reader progress only. No bundled text, completion, delete or reward actions.
struct ReadingArchiveView: View {
    @ObservedObject var appModel: LimitBreakAppModel

    private var archivedTasks: [QuestTask] {
        ReadingArchive.tasks(in: appModel.state.tasks)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Saved reading progress")
                    .font(.title2.weight(.bold))
                Text("Your saved chapter history and notes are read-only. Previously earned XP stays in your profile.")
                    .font(.subheadline)
                    .foregroundColor(LBTheme.textSecondary)
                if archivedTasks.isEmpty {
                    Text("No saved reading history.")
                        .foregroundColor(LBTheme.textSecondary)
                }
                ForEach(archivedTasks) { task in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(task.title).font(.headline)
                        Text(task.isCompleted ? "Completed" : "Archived in progress")
                            .font(.caption)
                            .foregroundColor(LBTheme.textSecondary)
                        Text("\(task.chapters.filter(\.isCompleted).count) of \(task.chapters.count) chapters completed")
                            .font(.subheadline)
                        Text("\(task.chapters.filter(\.isCompleted).reduce(0) { $0 + ($1.xpReward ?? 0) }) XP from completed chapters")
                            .font(.caption)
                            .foregroundColor(LBTheme.cyan)
                        Text("Started \(task.createdAt.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                        if let completedAt = task.completedAt {
                            Text("Completed \(completedAt.formatted(date: .abbreviated, time: .omitted))")
                                .font(.caption)
                        }
                        if let notes = task.notes, !notes.isEmpty {
                            Text(notes).textSelection(.enabled)
                        }
                        ForEach(task.chapters) { chapter in
                            VStack(alignment: .leading, spacing: 6) {
                                Label(chapter.title, systemImage: chapter.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.subheadline)
                                Text(chapter.isCompleted ? "Completed · \(chapter.xpReward ?? 0) XP" : "Not completed")
                                    .font(.caption)
                                    .foregroundColor(LBTheme.textSecondary)
                                if let notes = chapter.notes, !notes.isEmpty {
                                    Text(notes).font(.subheadline).textSelection(.enabled)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 6)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .lbCard()
                }
            }
            .foregroundColor(.white)
            .padding(20)
        }
        .background(LBTheme.background.ignoresSafeArea())
        .navigationTitle("Reading archive")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MainTasksView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    @State private var selectedPillar: Pillar?

    var body: some View {
        if let profile = appModel.profile {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Main tasks")
                            .font(.title.weight(.black))
                            .tracking(0)
                            .foregroundColor(.white)
                        Text("Complete milestones to advance your skill trees")
                            .font(.caption)
                            .foregroundColor(LBTheme.textSecondary)
                    }

                    GentleQuestPreferenceView(appModel: appModel)
                    ForEach(Pillar.allCases) { pillar in
                        let currentIndex = profile.progress(for: pillar)
                        let isMaxed = currentIndex >= 15
                        let currentTaskText = isMaxed
                            ? "You have mastered this pillar's foundational tasks!"
                            : (LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: currentIndex, gentle: profile.usesGentleQuests) ?? "")

                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Image(systemName: pillar.symbolName).foregroundColor(pillar.color)
                                Text("THE \(pillar.displayName.uppercased()) PILLAR")
                                    .font(.headline.weight(.black))
                                    .tracking(1.5)
                                    .foregroundColor(pillar.color)
                                Spacer()
                                Button("View Tree") {
                                    selectedPillar = pillar
                                }
                                .font(.caption.weight(.bold))
                                .foregroundColor(pillar.color)
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                if !isMaxed {
                                    Text("TASK \(currentIndex + 1) OF 15")
                                        .font(.caption2.weight(.black))
                                        .tracking(1.5)
                                        .foregroundColor(pillar.color)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(pillar.color.opacity(0.18))
                                        .clipShape(Capsule())
                                }
                                Text(currentTaskText)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(.white)
                                if !isMaxed {
                                    QuestAlternativeLabel(text: LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: currentIndex, gentle: true) ?? "Choose an accessible smaller step.", selected: profile.usesGentleQuests)
                                }
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.black.opacity(0.35))
                            .cornerRadius(12)

                            if isMaxed {
                                HStack {
                                    Image(systemName: "trophy.fill").foregroundColor(LBTheme.gold)
                                    Text("Mastered")
                                        .font(.subheadline.weight(.black))
                                        .tracking(0)
                                        .foregroundColor(LBTheme.gold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(LBTheme.gold.opacity(0.12))
                                .cornerRadius(10)
                            } else {
                                Button {
                                    appModel.completeMainTask(pillar: pillar)
                                } label: {
                                    Label("COMPLETE TASK (+50 XP)", systemImage: "checkmark.circle.fill")
                                        .font(.subheadline.weight(.black))
                                        .tracking(1)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 14)
                                        .background(pillar.color)
                                        .foregroundColor(.white)
                                        .cornerRadius(10)
                                }
                            }
                        }
                        .padding(18)
                        .lbCard(border: pillar.color.opacity(0.4))
                    }
                }
                .padding(20)
            }
            .background(LBTheme.background.ignoresSafeArea())
            .sheet(item: $selectedPillar) { pillar in
                SkillTreeDetailView(appModel: appModel, pillar: pillar)
            }
        }
    }
}

struct SkillTreeDetailView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    let pillar: Pillar
    @Environment(\.dismiss) private var dismiss
    @State private var tab = 0

    var body: some View {
        let profile = appModel.profile
        let currentIndex = profile?.progress(for: pillar) ?? 0
        let tasks = LimitBreakCatalog.mainTasks[pillar] ?? []
        let pillarLevel = ProgressionEngine.calculatePillarLevel(xp: profile?.pillarXP[pillar] ?? 0)
        let trees = LimitBreakCatalog.skillTrees.filter { $0.pillar == pillar }

        NavigationStack {
            VStack(spacing: 12) {
                GentleQuestPreferenceView(appModel: appModel).padding(.horizontal, 16)
                Picker("Section", selection: $tab) {
                    Text("15 Milestones").tag(0)
                    Text("Skill Trees").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                ScrollView {
                    if tab == 0 {
                        VStack(spacing: 14) {
                            ForEach(Array(tasks.enumerated()), id: \.offset) { index, taskText in
                                let isCompleted = index < currentIndex
                                let isActive = index == currentIndex
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: isCompleted ? "checkmark.circle.fill" : (isActive ? "smallcircle.filled.circle.fill" : "lock.fill"))
                                        .foregroundColor(isCompleted || isActive ? pillar.color : LBTheme.textMuted)
                                        .padding(.top, 2)

                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text("TASK \(index + 1)")
                                                .font(.caption2.weight(.black))
                                                .foregroundColor(isCompleted || isActive ? pillar.color : LBTheme.textMuted)
                                            Spacer()
                                            if isActive {
                                                Button("COMPLETE") {
                                                    appModel.completeMainTask(pillar: pillar)
                                                }
                                                .font(.caption2.weight(.black))
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 5)
                                                .background(pillar.color)
                                                .foregroundColor(.white)
                                                .clipShape(Capsule())
                                            }
                                        }
                                        Text(LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: index, gentle: profile?.usesGentleQuests ?? true) ?? taskText)
                                            .font(.subheadline)
                                            .strikethrough(isCompleted)
                                            .foregroundColor(isCompleted ? LBTheme.textMuted : (isActive ? .white : LBTheme.textSecondary))
                                        if isActive {
                                            QuestAlternativeLabel(text: LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: index, gentle: true) ?? "Choose an accessible smaller step.", selected: profile?.usesGentleQuests ?? true)
                                        }
                                    }
                                }
                                .padding(14)
                                .lbCard(border: isActive ? pillar.color : LBTheme.border)
                                .opacity(index > currentIndex ? 0.55 : 1.0)
                            }
                        }
                        .padding(16)
                    } else {
                        VStack(spacing: 16) {
                            ForEach(trees) { tree in
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(tree.name.uppercased())
                                        .font(.headline.weight(.black))
                                        .foregroundColor(Color(hex: tree.accentHex))
                                    Text("Current \(pillar.displayName) Level: \(pillarLevel)")
                                        .font(.caption)
                                        .foregroundColor(LBTheme.textSecondary)

                                    ForEach(tree.nodes) { node in
                                        let unlocked = pillarLevel >= node.requiredLevel
                                        HStack {
                                            Image(systemName: unlocked ? "checkmark.seal.fill" : "lock.fill")
                                                .foregroundColor(unlocked ? Color(hex: tree.accentHex) : LBTheme.textMuted)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(node.name).font(.subheadline.weight(.bold)).foregroundColor(.white)
                                                Text(node.description).font(.caption).foregroundColor(LBTheme.textSecondary)
                                            }
                                            Spacer()
                                            Text("Lv.\(node.requiredLevel)")
                                                .font(.caption.weight(.black))
                                                .foregroundColor(unlocked ? Color(hex: tree.accentHex) : LBTheme.textMuted)
                                        }
                                        .padding(12)
                                        .lbCard()
                                        .opacity(unlocked ? 1.0 : 0.55)
                                    }
                                }
                                .padding(16)
                                .lbCard()
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .background(LBTheme.background.ignoresSafeArea())
            .navigationTitle("The \(pillar.displayName) Tree")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct GentleQuestPreferenceView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    var compact = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(compact ? "Gentler quests" : "Use gentler quests", isOn: Binding(
                get: { appModel.profile?.usesGentleQuests ?? true },
                set: { appModel.updateProfile(prefersGentleQuests: $0) }
            )).font(.subheadline.weight(.semibold)).tint(LBTheme.cyan)
            Text(compact ? "Same XP · Resets at midnight UTC" : "Choose the version that fits you today. Gentler versions earn the same quest XP and can include rest, planning or asking for support.")
                .font(.caption).foregroundColor(LBTheme.textSecondary)
        }.padding(16).lbCard()
    }
}

struct QuestAlternativeLabel: View {
    let text: String
    let selected: Bool
    var body: some View {
        Text(selected ? "Gentler version selected. Adapt this step to your circumstances." : "Gentler option: \(text)")
            .font(.caption).foregroundColor(LBTheme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ChapterDailyQuestRow: View {
    @ObservedObject var appModel: LimitBreakAppModel
    let quest: DailyCoreQuest
    let now: Date
    var showAlternative = true
    var body: some View {
        let gentle = appModel.profile?.usesGentleQuests ?? true
        let done = appModel.isCoreQuestCompletedToday(questID: quest.id, now: now)
        VStack(alignment: .leading, spacing: 10) {
            Button { if !done { appModel.completeCoreQuest(questID: quest.id) } } label: {
                HStack(spacing: 12) {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .font(.title2).foregroundColor(LBTheme.cyan).frame(minWidth: 32, minHeight: 44)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(LimitBreakCatalog.questDescription(quest, gentle: gentle))
                            .font(.subheadline.weight(.medium)).foregroundColor(done ? LBTheme.textMuted : .white)
                        Text("\(quest.pillar.displayName) · +\(quest.xpReward) XP\(done ? " · Completed today" : "")")
                            .font(.caption).foregroundColor(LBTheme.textSecondary)
                    }
                    Spacer(minLength: 0)
                }.multilineTextAlignment(.leading)
            }.disabled(done)
            if showAlternative { QuestAlternativeLabel(text: LimitBreakCatalog.questDescription(quest, gentle: true), selected: gentle) }
        }.padding(16).lbCard()
    }
}

struct ChapterRecapView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var refreshStart = Date()
    @State private var choosingFocus = false
    @State private var selectedMode: AppMode = .custom
    @State private var selectedPillars: [Pillar] = [.physical, .mental]

    var body: some View {
        TimelineView(.periodic(from: refreshStart, by: 30)) { context in
            let chapter = ChapterJourney.snapshot(state: appModel.state, now: context.date)
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text(chapter.title).font(.subheadline.weight(.semibold)).foregroundColor(LBTheme.cyan)
                    Text(chapter.personalDay > 15 ? "Your first 15 days" : "Your chapter so far").font(.largeTitle.weight(.semibold))
                    if chapter.startDayKey == nil {
                        Text("Begin a chapter to start your personal day one.").foregroundColor(LBTheme.textSecondary)
                    } else {
                        Text(chapter.personalDay > 15 ? "Your opening chapter's calendar window has ended. Every recorded action below is yours to keep." : "Day \(max(1, chapter.personalDay)) of 15. This recap is still growing. It becomes final after day 15 ends at midnight UTC.")
                            .foregroundColor(LBTheme.textSecondary)
                        VStack(spacing: 18) {
                            recapRow("Daily quests completed", value: "\(chapter.completedQuestCount)")
                            recapRow("Daily quest XP", value: "\(chapter.earnedQuestXP)")
                            recapRow("Days with daily quests", value: "\(chapter.activeDays)")
                            recapRow("Days with all daily quests", value: "\(chapter.completedDays)")
                            recapRow("Past days without daily quests", value: "\(chapter.missedDays)")
                        }.padding(20).lbCard()
                        Text("Counts use dated daily quest records from your first 15 UTC days. Other tasks, workouts and later XP remain on your device. Missed days stay blank, and your earned XP stays yours.")
                            .font(.footnote).foregroundColor(LBTheme.textSecondary)
                        if chapter.isRecapAvailable {
                            Text("Choose what comes next").font(.title2.weight(.semibold))
                            Text("Continue at your own pace. Your XP, character, task progress and history carry forward.").foregroundColor(LBTheme.textSecondary)
                            Button { continueWith(mode: .full, pillars: Pillar.allCases) } label: {
                                recapChoice("Balanced path", subtitle: "Ongoing tasks across all four pillars", symbol: "square.grid.2x2")
                            }
                            Button { selectedMode = .custom; choosingFocus = true } label: {
                                recapChoice("Focused path", subtitle: "Choose two pillars for your ongoing tasks", symbol: "scope")
                            }
                            Text("Tasks Only is also available in Profile → Experience and path.").font(.caption).foregroundColor(LBTheme.textSecondary)
                        }
                    }
                }.padding(22).frame(maxWidth: 600).frame(maxWidth: .infinity)
            }.background(LBTheme.background).navigationTitle("Chapter recap").navigationBarTitleDisplayMode(.inline)
        }
        .onChange(of: scenePhase) { phase in if phase == .active { refreshStart = Date() } }
        .sheet(isPresented: $choosingFocus) {
            AppModeSelectionView(selectedMode: $selectedMode, selectedPillars: $selectedPillars, onConfirm: { pillars in
                choosingFocus = false
                continueWith(mode: selectedMode, pillars: pillars)
            }, onBack: { choosingFocus = false })
        }
    }
    private func continueWith(mode: AppMode, pillars: [Pillar]) {
        appModel.updateProfile(experienceMode: .tasks, appMode: mode, enabledPillars: pillars)
        if appModel.profile?.experienceMode == .tasks {
            appModel.activeShellPage = .tabs
            dismiss()
        }
    }
    private func recapRow(_ title: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text(title).font(.subheadline).foregroundColor(LBTheme.textSecondary)
            Spacer(minLength: 0)
            Text(value).font(.title2.weight(.semibold)).monospacedDigit()
        }
    }
    private func recapChoice(_ title: String, subtitle: String, symbol: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.title2).foregroundColor(LBTheme.cyan)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline).foregroundColor(.white)
                Text(subtitle).font(.caption).foregroundColor(LBTheme.textSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "arrow.right").foregroundColor(LBTheme.cyan)
        }.multilineTextAlignment(.leading).padding(20).lbCard(border: LBTheme.cyan.opacity(0.4))
    }
}
