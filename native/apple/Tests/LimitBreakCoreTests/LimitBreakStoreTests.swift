import Foundation
import XCTest
@testable import LimitBreakCore

final class LimitBreakStoreTests: XCTestCase {
    private func date(_ iso: String) -> Date {
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: iso) ?? Date(timeIntervalSince1970: 0)
    }

    private func tempStoreURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("limitbreak-tests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("limitbreak-state-v2.json")
    }

    @MainActor
    func testOnboardingTasksAndPersonalReadingChapters() async throws {
        let url = tempStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let store = try LimitBreakStore(fileURL: url)
        let now = date("2026-06-01T10:00:00Z")
        let profile = try store.createProfile(
            displayName: "Alex",
            senseiID: "sensei_2",
            experienceMode: .tasks,
            appMode: .full, now: now
        )
        XCTAssertEqual(profile.displayName, "Alex")
        XCTAssertEqual(profile.enabledPillars, Pillar.allCases)

        // General task splits XP across 4 pillars cleanly
        let generalTask = try store.addTask(title: "Clean workspace", scope: .general, difficulty: 5, now: now)
        XCTAssertEqual(generalTask.xpReward, 45)
        try store.completeTask(id: generalTask.id, now: now)
        XCTAssertEqual(store.state.profile?.pillarXP.physical, 12)
        XCTAssertEqual(store.state.profile?.pillarXP.mental, 12)
        XCTAssertEqual(store.state.profile?.pillarXP.wealth, 12)
        XCTAssertEqual(store.state.profile?.pillarXP.vitality, 12)

        // Reopen reverses the general award
        try store.reopenTask(id: generalTask.id)
        XCTAssertEqual(store.state.profile?.pillarXP.total, 0)

        let book = try store.addTask(
            title: "Personal reading", scope: .mental, difficulty: 8,
            chapters: [TaskChapter(title: "First chapter", xpReward: 15)], now: now
        )

        // Complete first chapter awards exact XP; prior avatar unlocks survive reopening.
        let firstChapter = try XCTUnwrap(book.chapters.first)
        let outcome = try store.completeChapter(taskID: book.id, chapterID: firstChapter.id, notes: "Great start", now: now)
        XCTAssertEqual(store.state.profile?.pillarXP.mental, firstChapter.xpReward)
        XCTAssertTrue(outcome.newlyUnlockedAvatarLevels.isEmpty)

        // Reload from disk and verify persistence
        let reloaded = try LimitBreakStore(fileURL: url)
        XCTAssertEqual(reloaded.state, store.state)
    }

    @MainActor
    func testReadingArchivePreservesSavedDataAndDoesNotCapturePersonalTasks() async throws {
        let url = tempStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = try LimitBreakStore(fileURL: url)
        let now = date("2026-06-01T10:00:00Z")
        try store.createProfile(displayName: "Reader", experienceMode: .tasks, appMode: .full, now: now)
        let chapterIDs = (1...20).map { String(format: "ah-ch%02d", $0) } + ["ah-conclusion"]
        let chapters = chapterIDs.map {
            TaskChapter(id: $0, title: "Saved chapter \($0)", xpReward: 15, pdfFile: "\($0).pdf", notes: "Saved note \($0)")
        }
        let archived = try store.addTask(title: "Atomic Habits", scope: .mental, difficulty: 8, chapters: chapters, tags: ["book", "reading"], now: now)
        try store.completeChapter(taskID: archived.id, chapterID: chapterIDs[0], notes: "Existing insight", now: now)
        let personal = try store.addTask(title: "Atomic Habits", scope: .mental, difficulty: 5, now: now)
        let ordinaryReading = try store.addTask(title: "Reading", scope: .mental, difficulty: 5, chapters: [TaskChapter(title: "Chapter one")], tags: ["book", "reading"], now: now)
        XCTAssertFalse(ReadingArchive.contains(personal))
        XCTAssertFalse(ReadingArchive.contains(ordinaryReading))
        let before = store.state
        let savedBytes = try Data(contentsOf: url)
        let reloaded = try LimitBreakStore(fileURL: url)
        let archive = ReadingArchive.tasks(in: reloaded.state.tasks)
        XCTAssertEqual(archive.count, 1)
        XCTAssertEqual(archive.first?.id, archived.id)
        XCTAssertEqual(archive.first?.chapters[0].notes, "Existing insight")
        XCTAssertEqual(archive.first?.chapters[1].notes, "Saved note ah-ch02")
        XCTAssertEqual(reloaded.state.profile?.pillarXP.mental, 15)
        XCTAssertEqual(reloaded.state, before)
        XCTAssertEqual(try Data(contentsOf: url), savedBytes)

        // Completed books also remain available; classification never requires an active status.
        var completed = try XCTUnwrap(archive.first)
        completed.isCompleted = true
        completed.completedAt = date("2026-06-01T10:00:00Z")
        XCTAssertTrue(ReadingArchive.contains(completed))
        var titleCollision = completed
        titleCollision.chapters[0] = TaskChapter(title: "Personal chapter", pdfFile: "personal.pdf")
        XCTAssertFalse(ReadingArchive.contains(titleCollision))
        try store.completeTask(id: personal.id, now: now)
        XCTAssertTrue(try XCTUnwrap(store.state.tasks.first { $0.id == personal.id }).isCompleted)
    }

    @MainActor
    func testHabitsBuildQuitCoreQuestsMainTasksAndAchievements() async throws {
        let url = tempStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let store = try LimitBreakStore(fileURL: url)
        let day1 = date("2026-06-01T10:00:00Z")
        let day2 = date("2026-06-02T10:00:00Z")
        let day3 = date("2026-06-03T10:00:00Z")

        try store.createProfile(displayName: "Jordan", experienceMode: .challenge, appMode: .full, now: day1)

        // Max 2 quit habits guard
        let q1 = try store.addHabit(title: "No soda", scope: .general, kind: .quit, difficulty: 10, now: day1)
        let q2 = try store.addHabit(title: "No late scrolling", scope: .general, kind: .quit, difficulty: 8, now: day1)
        XCTAssertThrowsError(try store.addHabit(title: "Third quit", scope: .general, kind: .quit, difficulty: 5, now: day1))

        // Day 1 complete, Day 2 slip resets streak, Day 3 complete starts at streak 1
        try store.completeHabit(id: q1.id, now: day1)
        XCTAssertEqual(store.state.habits.first(where: { $0.id == q1.id })?.streak, 1)
        try store.failHabit(id: q1.id, now: day2)
        XCTAssertEqual(store.state.habits.first(where: { $0.id == q1.id })?.streak, 0)
        try store.completeCoreQuest(questID: "q_2", now: day2)
        try store.completeHabit(id: q1.id, now: day3)
        XCTAssertEqual(store.state.habits.first(where: { $0.id == q1.id })?.streak, 1)
        try store.deleteHabit(id: q2.id)

        // Core quests are idempotent per UTC day
        try store.completeCoreQuest(questID: "q_1", now: day1)
        try store.completeCoreQuest(questID: "q_1", now: day1)
        XCTAssertEqual(store.state.questCompletions.count, 2)
        XCTAssertEqual(Set(store.state.questCompletions.map(\.questID)), Set(["q_1", "q_2"]))

        // Main task advances up to 15
        for _ in 0..<16 {
            try store.completeMainTask(pillar: .physical, now: day3)
        }
        XCTAssertEqual(store.state.profile?.progress(for: .physical), 15)

        // Custom workout + battle log unlock First Blood & The Architect
        try store.saveCustomWorkout(
            name: "Push Day",
            exercises: [RoutineExercise(exerciseID: "ex_1", sets: 3, reps: 12)]
        )
        try store.logWorkoutSession(workoutName: "Push Day", xpEarned: 120, now: day3)
        XCTAssertEqual(store.state.battleLog.count, 1)
        let unlocked = Set(store.state.profile?.unlockedAchievements ?? [])
        XCTAssertTrue(unlocked.contains("a_first_blood"))
        XCTAssertTrue(unlocked.contains("a_creator"))
        XCTAssertTrue(unlocked.contains("a_dedication"))
    }

    @MainActor
    func testBackupExportImportAndCorruptionPreservation() async throws {
        let url = tempStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let store = try LimitBreakStore(fileURL: url)
        try store.createProfile(displayName: "Taylor")
        try store.addTask(title: "Read 10 pages", scope: .mental, difficulty: 4)
        let backup = try store.exportBackupJSON()

        try store.resetAllData()
        XCTAssertNil(store.state.profile)
        try store.importBackupJSON(backup)
        XCTAssertEqual(store.state.profile?.displayName, "Taylor")
        XCTAssertEqual(store.state.tasks.count, 1)

        for invalid in [Data("corrupt".utf8), Data("{\"schemaVersion\":99}".utf8)] {
            try invalid.write(to: url)
            XCTAssertThrowsError(try LimitBreakStore(fileURL: url))
            XCTAssertEqual(try Data(contentsOf: url), invalid)
        }
    }
}
