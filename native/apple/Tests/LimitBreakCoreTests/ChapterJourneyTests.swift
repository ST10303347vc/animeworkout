import Foundation
import XCTest
@testable import LimitBreakCore

final class ChapterJourneyTests: XCTestCase {
    private func date(_ text: String) -> Date { ISO8601DateFormatter().date(from: text)! }
    private func completion(_ id: String, _ text: String, xp: Int = 50, key: String? = nil) -> DailyQuestCompletion {
        let time = date(text)
        return DailyQuestCompletion(questID: id, dayKey: key ?? LimitBreakClock.dayKey(for: time), completedAt: time, earnedXP: xp)
    }

    func testLateArrivalPersonalDayMissedDaysAndLiveRecapBoundaries() {
        let profile = UserProfile(displayName: "Late arrival", challengeStartDayKey: "2027-01-20")
        var state = LimitBreakState(profile: profile)
        let first = ChapterJourney.snapshot(state: state, now: date("2027-01-20T23:59:59Z"))
        XCTAssertEqual(first.personalDay, 1)
        XCTAssertEqual(first.title, ChapterJourney.januaryTitle)
        XCTAssertEqual(first.missedDays, 0)
        XCTAssertFalse(first.isRecapAvailable)
        state.questCompletions = [completion("q_1", "2027-01-20T12:00:00Z")]
        let day14 = ChapterJourney.snapshot(state: state, now: date("2027-02-02T23:59:59Z"))
        XCTAssertEqual(day14.personalDay, 14)
        XCTAssertFalse(day14.isRecapAvailable)
        let day15 = ChapterJourney.snapshot(state: state, now: date("2027-02-03T00:00:00Z"))
        XCTAssertTrue(day15.isRecapAvailable)
        XCTAssertEqual(day15.personalDay, 15)
        XCTAssertEqual(day15.missedDays, 13)
        let later = ChapterJourney.snapshot(state: state, now: date("2027-02-20T00:00:00Z"))
        XCTAssertEqual(later.daysElapsed, 15)
        XCTAssertEqual(later.missedDays, 14)
        XCTAssertEqual(later.activeDays, 1)
        XCTAssertEqual(later.earnedQuestXP, 50)
        XCTAssertEqual(ChapterJourney.snapshot(state: state, now: date("2027-01-19T23:59:59Z")).personalDay, 0)
        XCTAssertEqual(ChapterJourney.snapshot(state: LimitBreakState(), now: date("2027-01-20T00:00:00Z")).personalDay, 0)
    }

    func testRecapUsesOnlyFirst15DatedUniqueCoreQuestRecords() {
        var state = LimitBreakState(profile: UserProfile(displayName: "Recap", globalXP: 9000, challengeStartDayKey: "2027-01-01"))
        state.questCompletions = [
            completion("q_1", "2027-01-01T12:00:00Z", xp: 99), // Later duplicate: earliest wins.
            completion("q_1", "2027-01-01T10:00:00Z", xp: 50),
            completion("q_2", "2027-01-01T10:00:00Z", xp: 30),
            completion("q_3", "2027-01-01T10:00:00Z", xp: 50),
            completion("q_4", "2027-01-01T10:00:00Z", xp: 80),
            completion("q_1", "2026-12-31T23:59:59Z"),
            completion("q_1", "2027-01-16T00:00:00Z"),
            completion("unknown", "2027-01-02T12:00:00Z"),
            completion("q_1", "2027-01-02T12:00:00Z", key: "2027-01-03"),
            completion("q_1", "2027-01-15T23:59:59Z"),
        ]
        let live = ChapterJourney.snapshot(state: state, now: date("2027-01-15T00:00:00Z"))
        XCTAssertEqual(live.completedQuestCount, 4)
        XCTAssertEqual(live.earnedQuestXP, 210)
        XCTAssertEqual(live.completedDays, 1)
        let final = ChapterJourney.snapshot(state: state, now: date("2027-01-16T00:00:00Z"))
        XCTAssertEqual(final.completedQuestCount, 5)
        XCTAssertEqual(final.earnedQuestXP, 260)
        XCTAssertEqual(final.activeDays, 2)
        XCTAssertEqual(final.missedDays, 13)
        XCTAssertEqual(final.completedDays, 1)
    }

    func testCampaignUsesGregorianLocalStartAndEvergreenOutsideJanuary() {
        var calendar = Calendar(identifier: .buddhist)
        calendar.timeZone = TimeZone(secondsFromGMT: 2 * 3600)!
        XCTAssertEqual(ChapterJourney.campaignTitle(startedAt: date("2026-12-31T22:00:00Z"), calendar: calendar), ChapterJourney.januaryTitle)
        XCTAssertEqual(ChapterJourney.campaignTitle(startedAt: date("2027-01-31T22:00:00Z"), calendar: calendar), ChapterJourney.evergreenTitle)
        XCTAssertEqual(ChapterJourney.campaignTitle(startedAt: date("2028-01-01T00:00:00Z"), calendar: calendar), ChapterJourney.evergreenTitle)
        let profile = UserProfile(displayName: "Local New Year", challengeStartDayKey: "2026-12-31", challengeCampaignTitle: ChapterJourney.januaryTitle)
        XCTAssertEqual(ChapterJourney.snapshot(state: LimitBreakState(profile: profile), now: date("2027-01-01T00:00:00Z")).title, ChapterJourney.januaryTitle)
    }

    @MainActor
    func testLegacyOptionalFieldsDecodeWithoutChangingIDsOrXP() async throws {
        let profile = UserProfile(displayName: "Legacy", senseiID: "sensei_1", globalXP: 123, challengeStartDayKey: "2026-12-01")
        let data = try JSONEncoder().encode(profile)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "prefersGentleQuests")
        object.removeValue(forKey: "challengeCampaignTitle")
        let restored = try JSONDecoder().decode(UserProfile.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertEqual(restored.senseiID, "sensei_1")
        XCTAssertEqual(restored.globalXP, 123)
        XCTAssertFalse(restored.usesGentleQuests)
        XCTAssertEqual(LimitBreakCatalog.sensei(for: restored.senseiID).id, "sensei_2")
        XCTAssertEqual(LimitBreakCatalog.sensei(for: "unknown").wallpaperAsset, "avatar-8")
        XCTAssertTrue(LimitBreakCatalog.senseis.allSatisfy { !$0.requiresPasscode })
        // Load an actual old snapshot without writing a migration or changing custody bytes.
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("legacy-chapter-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        var snapshotObject = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(LimitBreakState(profile: restored))) as? [String: Any])
        snapshotObject["profile"] = object
        let legacyBytes = try JSONSerialization.data(withJSONObject: snapshotObject)
        try legacyBytes.write(to: url)
        let store = try LimitBreakStore(fileURL: url)
        XCTAssertEqual(store.state.profile?.senseiID, "sensei_1")
        XCTAssertEqual(store.state.profile?.globalXP, 123)
        XCTAssertEqual(try Data(contentsOf: url), legacyBytes)
    }

    @MainActor
    func testGentleCompletionAndContinuingPathsPreserveRewardsAndHistory() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("chapter-tests-\(UUID().uuidString)").appendingPathComponent("state.json")
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = try LimitBreakStore(fileURL: url)
        let now = date("2027-01-20T12:00:00Z")
        try store.createProfile(displayName: "Continue", now: now)
        XCTAssertTrue(try XCTUnwrap(store.state.profile).usesGentleQuests)
        try store.completeCoreQuest(questID: "q_1", now: now)
        try store.completeMainTask(pillar: .physical, now: now)
        let before = store.state
        try store.updateProfile(experienceMode: .tasks, appMode: .custom, enabledPillars: [.mental], prefersGentleQuests: false, now: date("2027-02-10T12:00:00Z"))
        XCTAssertEqual(store.state.profile?.globalXP, before.profile?.globalXP)
        XCTAssertEqual(store.state.profile?.challengeStartDayKey, before.profile?.challengeStartDayKey)
        XCTAssertEqual(store.state.profile?.challengeCampaignTitle, before.profile?.challengeCampaignTitle)
        XCTAssertEqual(store.state.profile?.mainTaskProgress, before.profile?.mainTaskProgress)
        XCTAssertEqual(store.state.questCompletions, before.questCompletions)
        XCTAssertEqual(store.state.tasks, before.tasks)
        try store.updateProfile(experienceMode: .challenge, appMode: .full, now: date("2027-03-10T12:00:00Z"))
        XCTAssertEqual(store.state.profile?.challengeStartDayKey, before.profile?.challengeStartDayKey)
        XCTAssertEqual(store.state.questCompletions.first?.earnedXP, 50)
        XCTAssertEqual(store.state.profile?.globalXP, 100)
        let reloaded = try LimitBreakStore(fileURL: url)
        XCTAssertEqual(reloaded.state, store.state)
    }

    func testAllQuestAlternativesKeepIDsRewardsAndOrdinalSlots() {
        XCTAssertEqual(LimitBreakCatalog.coreQuests.map(\.id), ["q_1", "q_2", "q_3", "q_4"])
        XCTAssertEqual(LimitBreakCatalog.coreQuests.map(\.xpReward), [50, 30, 50, 80])
        for quest in LimitBreakCatalog.coreQuests {
            XCTAssertFalse(LimitBreakCatalog.questDescription(quest, gentle: true).isEmpty)
            XCTAssertEqual(LimitBreakCatalog.questDescription(quest, gentle: false), quest.questDescription)
        }
        for pillar in Pillar.allCases {
            XCTAssertEqual(LimitBreakCatalog.mainTasks[pillar]?.count, 15)
            let alternatives = (0..<15).compactMap { LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: $0, gentle: true) }
            XCTAssertEqual(Set(alternatives).count, 15)
            for index in 0..<15 {
                XCTAssertNotNil(LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: index, gentle: true))
                XCTAssertEqual(LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: index, gentle: false), LimitBreakCatalog.mainTasks[pillar]?[index])
            }
            XCTAssertNil(LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: -1, gentle: true))
            XCTAssertNil(LimitBreakCatalog.mainTaskDescription(pillar: pillar, index: 15, gentle: true))
        }
    }
}
