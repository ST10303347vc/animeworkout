import SwiftUI
import UniformTypeIdentifiers
import LimitBreakCore

struct HubView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    let onProfileTap: () -> Void

    var body: some View {
        if let profile = appModel.profile {
            let aura = ProgressionEngine.dominantAura(for: profile.pillarXP)
            let auraColor = Color(hex: aura.hex)
            let xpProgress = ProgressionEngine.globalXPProgress(totalXP: profile.globalXP)
            let title = ProgressionEngine.userTitle(globalLevel: profile.globalLevel, dominantPillar: aura.pillar)
            let initial = String(profile.displayName.prefix(1)).uppercased()

            ScrollView {
                VStack(spacing: 22) {
                    Button(action: onProfileTap) {
                        PowerLevelRingView(
                            initial: initial.isEmpty ? "?" : initial,
                            progressPercent: xpProgress.progressPercentage,
                            accentColor: auraColor,
                            size: 154
                        )
                    }
                    .padding(.top, 12)
                    .accessibilityLabel("Open profile")

                    VStack(spacing: 4) {
                        Text(profile.displayName)
                            .font(.title2.weight(.black))
                            .tracking(0)
                            .foregroundColor(.white)
                        Text("GLOBAL LEVEL \(xpProgress.currentLevel)")
                            .font(.caption.weight(.bold))
                            .tracking(0)
                            .foregroundColor(LBTheme.textMuted)
                        Text(title)
                            .font(.footnote.weight(.heavy))
                            .tracking(0)
                            .foregroundColor(auraColor)
                    }

                    // Global XP Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            Text("\(xpProgress.currentLevel)")
                                .font(.headline.weight(.black))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .background(auraColor)
                                .cornerRadius(10)

                            Text("Global rank")
                                .font(.subheadline.weight(.heavy))
                                .tracking(0)
                                .foregroundColor(.white)

                            Spacer()

                            Text(String(format: "%.1f%%", xpProgress.progressPercentage))
                                .font(.headline.weight(.black))
                                .foregroundColor(auraColor)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(LBTheme.inputBackground)
                                Capsule()
                                    .fill(auraColor)
                                    .frame(width: max(8, geo.size.width * CGFloat(xpProgress.progressPercentage / 100.0)))
                            }
                        }
                        .frame(height: 10)

                        Text("\(xpProgress.xpInCurrentLevel) / \(xpProgress.xpNeededForNextLevel) XP to Level \(xpProgress.currentLevel + 1)")
                            .font(.caption)
                            .foregroundColor(LBTheme.textMuted)
                    }
                    .padding(20)
                    .lbCard()

                    if !profile.enabledPillars.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Skills centers")
                                .font(.caption.weight(.heavy))
                                .tracking(0)
                                .foregroundColor(LBTheme.textSecondary)

                            RadarChartView(pillarXP: profile.pillarXP, size: 250)

                            ForEach(profile.enabledPillars) { pillar in
                                let xp = profile.pillarXP[pillar]
                                let level = ProgressionEngine.calculatePillarLevel(xp: xp)
                                HStack(spacing: 14) {
                                    Image(systemName: pillar.symbolName)
                                        .font(.headline)
                                        .foregroundColor(pillar.color)
                                        .frame(width: 36, height: 36)
                                        .background(pillar.color.opacity(0.15))
                                        .cornerRadius(10)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(pillar.archetypeTitle)
                                            .font(.subheadline.weight(.heavy))
                                            .foregroundColor(pillar.color)
                                        Text("Lv. \(level)")
                                            .font(.caption)
                                            .foregroundColor(LBTheme.textMuted)
                                    }

                                    Spacer()

                                    Text("\(xp) XP")
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(pillar.color)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(pillar.color.opacity(0.14))
                                        .cornerRadius(8)
                                }
                                .padding(14)
                                .lbCard()
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(LBTheme.background.ignoresSafeArea())
        }
    }
}

struct ProfileView: View {
    @ObservedObject var appModel: LimitBreakAppModel
    let onBack: () -> Void

    @State private var showingEditName = false
    @State private var editedName = ""
    @State private var showingResetAlert = false
    @State private var showingBackupExporter = false
    @State private var backupDocument: LimitBreakBackupDocument?
    @State private var showingImporter = false

    var body: some View {
        if let profile = appModel.profile {
            let aura = ProgressionEngine.dominantAura(for: profile.pillarXP)
            let auraColor = Color(hex: aura.hex)
            let title = ProgressionEngine.userTitle(globalLevel: profile.globalLevel, dominantPillar: aura.pillar)
            let progress = ProgressionEngine.avatarLevelProgress(totalXP: profile.globalXP)
            let initial = String(profile.displayName.prefix(1)).uppercased()

            ScrollView {
                VStack(spacing: 24) {
                    HStack {
                        Text("Profile").font(.largeTitle.weight(.semibold))
                        Spacer()
                    }

                    // Profile Card
                    VStack(spacing: 12) {
                        if profile.experienceMode == .challenge {
                            let avatarColor = LBTheme.levelColor(for: progress.currentLevel)
                            Image(progress.currentAssetName)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 112, height: 112)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(avatarColor, lineWidth: 3))


                            Text(profile.displayName)
                                .font(.title3.weight(.black))
                                .tracking(0)
                                .foregroundColor(.white)

                            ChapterStatusLabel(appModel: appModel)
                        } else {
                            PowerLevelRingView(
                                initial: initial.isEmpty ? "?" : initial,
                                progressPercent: progress.progressPercent,
                                accentColor: auraColor,
                                size: 100,
                                strokeWidth: 4
                            )

                            Text(profile.displayName)
                                .font(.title3.weight(.black))
                                .tracking(0)
                                .foregroundColor(.white)

                            Text(title)
                                .font(.caption.weight(.bold))
                                .tracking(0)
                                .foregroundColor(auraColor)
                        }

                        Text(profile.experienceMode == .challenge ? "Guided chapter" : "Your ongoing task path")
                            .font(.caption).foregroundColor(LBTheme.textSecondary)

                    }
                    .padding(22)
                    .lbCard()

                    if !ReadingArchive.tasks(in: appModel.state.tasks).isEmpty {
                    NavigationLink {
                        ReadingArchiveView(appModel: appModel)
                    } label: {
                        HStack {
                            Label("Reading archive", systemImage: "archivebox")
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption)
                        }.foregroundColor(LBTheme.textSecondary).padding(16).lbCard()
                    }

                    }

                    GentleQuestPreferenceView(appModel: appModel)
                    // Settings & Data
                    ProfileSettingsSection(
                        appModel: appModel,
                        profile: profile,
                        onEditName: {
                            editedName = profile.displayName
                            showingEditName = true
                        },
                        onExportBackup: {
                            if let doc = appModel.makeBackupDocument() {
                                backupDocument = doc
                                showingBackupExporter = true
                            }
                        },
                        onImportFile: { showingImporter = true },
                        onReset: { showingResetAlert = true }
                    )
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 36)
            }
            .background(LBTheme.background.ignoresSafeArea())
            .alert("Edit Display Name", isPresented: $showingEditName) {
                TextField("Your name", text: $editedName)
                Button("Save") { appModel.updateProfile(displayName: editedName) }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Reset All Data?", isPresented: $showingResetAlert) {
                Button("Delete All Data", role: .destructive) { appModel.resetAllData() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently clears all XP, quests, habits, workouts, and challenge progress on this device.")
            }
            .fileExporter(
                isPresented: $showingBackupExporter,
                document: backupDocument,
                contentType: .json,
                defaultFilename: "limit-break-backup"
            ) { result in
                if case .failure(let error) = result {
                    appModel.actionError = error.localizedDescription
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.json, .data],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let first = urls.first {
                        appModel.importFile(at: first)
                    }
                case .failure(let error):
                    appModel.actionError = error.localizedDescription
                }
            }
        }
    }

    private func statColumn(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.weight(.black))
                .foregroundColor(.white)
            Text(label)
                .font(.caption2.weight(.bold))
                .tracking(1.5)
                .foregroundColor(LBTheme.textMuted)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ProfileSettingsSection: View {
    @ObservedObject var appModel: LimitBreakAppModel
    let profile: UserProfile
    let onEditName: () -> Void
    let onExportBackup: () -> Void
    let onImportFile: () -> Void
    let onReset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Settings and data")
                .font(.caption.weight(.bold))
                .tracking(0)
                .foregroundColor(LBTheme.textSecondary)

            Button(action: onEditName) {
                settingsRow(icon: "person.text.rectangle", title: "Display name", trailing: profile.displayName)
            }

            Button {
                appModel.showingPathPicker = true
            } label: {
                settingsRow(
                    icon: "arrow.triangle.branch",
                    title: "Experience and path",
                    trailing: profile.experienceMode == .challenge ? "Personal 15-day chapter" : "Tasks and pillars"
                )
            }

            if profile.experienceMode == .tasks {
                Button {
                    appModel.showingModePicker = true
                } label: {
                    settingsRow(
                        icon: "slider.horizontal.3",
                        title: "Active pillars",
                        trailing: "\(profile.enabledPillars.count) active"
                    )
                }
            }

            Toggle(isOn: Binding(
                get: { profile.hapticsEnabled },
                set: { appModel.updateProfile(hapticsEnabled: $0) }
            )) {
                Label("Haptic feedback", systemImage: "iphone.radiowaves.left.and.right")
                    .foregroundColor(.white)
                    .font(.subheadline.weight(.semibold))
            }
            .tint(LBTheme.cyan)
            .padding(14)
            .lbCard()

            Button(action: onExportBackup) {
                settingsRow(icon: "square.and.arrow.up", title: "Export JSON Backup", trailing: "Save")
            }

            Button(action: onImportFile) {
                settingsRow(icon: "square.and.arrow.down", title: "Import Backup or Legacy DB", trailing: ".json / .db")
            }

            Button(action: onReset) {
                HStack(spacing: 12) {
                    Image(systemName: "trash.fill")
                        .foregroundColor(LBTheme.crimson)
                    Text("Reset All Data")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(LBTheme.crimson)
                    Spacer()
                }
                .padding(14)
                .lbCard(border: LBTheme.crimson.opacity(0.6))
            }
        }
    }

    private func settingsRow(icon: String, title: String, trailing: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(LBTheme.textSecondary)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
            Spacer()
            Text(trailing)
                .font(.caption.weight(.bold))
                .foregroundColor(LBTheme.textSecondary)
            Image(systemName: "chevron.right")
                .font(.caption2)
                .foregroundColor(LBTheme.textMuted)
        }
        .padding(14)
        .lbCard()
    }
}
