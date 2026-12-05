import Foundation

public struct ChapterSnapshot: Equatable, Sendable {
    public let title: String
    public let startDayKey: String?
    public let personalDay: Int
    public let isRecapAvailable: Bool
    public let daysElapsed: Int
    public let activeDays: Int
    public let missedDays: Int
    public let completedQuestCount: Int
    public let earnedQuestXP: Int
    public let completedDays: Int
}

/// A derived view of dated daily quest history, never aggregate lifetime XP.
/// Chapter days follow the existing UTC reward boundary, including missed calendar days.
public enum ChapterJourney {
    public static let evergreenTitle = "Your 15-day chapter"
    public static let januaryTitle = "January 2027 · Opening chapter"

    public static func campaignTitle(startedAt: Date, calendar: Calendar = .current) -> String {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month], from: startedAt)
        return parts.year == 2027 && parts.month == 1 ? januaryTitle : evergreenTitle
    }

    public static func snapshot(state: LimitBreakState, now: Date = Date()) -> ChapterSnapshot {
        let key = state.profile?.challengeStartDayKey
        let start = key.flatMap(LimitBreakClock.date(fromDayKey:))
        let inferredTitle = key?.hasPrefix("2027-01-") == true ? januaryTitle : evergreenTitle
        let title = state.profile?.challengeCampaignTitle ?? inferredTitle
        guard let start, now >= start else {
            return ChapterSnapshot(title: title, startDayKey: key, personalDay: 0, isRecapAvailable: false,
                daysElapsed: 0, activeDays: 0, missedDays: 0, completedQuestCount: 0, earnedQuestXP: 0, completedDays: 0)
        }
        let day = LimitBreakClock.challengeDay(startDayKey: key, now: now)
        let elapsed = min(15, day)
        let end = start.addingTimeInterval(15 * 86_400)
        let validIDs = Set(LimitBreakCatalog.coreQuests.map(\.id))
        var unique: [String: DailyQuestCompletion] = [:]
        for completion in state.questCompletions {
            guard validIDs.contains(completion.questID),
                  completion.completedAt >= start, completion.completedAt < end, completion.completedAt <= now,
                  completion.dayKey == LimitBreakClock.dayKey(for: completion.completedAt) else { continue }
            let identity = completion.dayKey + ":" + completion.questID
            if unique[identity] == nil || completion.completedAt < unique[identity]!.completedAt {
                unique[identity] = completion
            }
        }
        let grouped = Dictionary(grouping: unique.values, by: \.dayKey)
        let pastDays = min(15, max(0, day - 1))
        let activePastDays = grouped.keys.filter { $0 < LimitBreakClock.dayKey(for: now) }.count
        return ChapterSnapshot(title: title, startDayKey: key, personalDay: day, isRecapAvailable: day >= 15,
            daysElapsed: elapsed, activeDays: grouped.count, missedDays: max(0, pastDays - activePastDays),
            completedQuestCount: unique.count, earnedQuestXP: unique.values.reduce(0) { $0 + $1.earnedXP },
            completedDays: grouped.values.filter { $0.count == validIDs.count }.count)
    }
}
