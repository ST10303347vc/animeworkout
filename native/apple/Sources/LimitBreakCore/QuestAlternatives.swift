import Foundation

extension LimitBreakCatalog {
    public static func questDescription(_ quest: DailyCoreQuest, gentle: Bool) -> String {
        guard gentle else { return quest.questDescription }
        switch quest.id {
        case "q_1": return "One minute of seated movement or a restful body check-in."
        case "q_2": return "Notice thirst and follow your personal hydration guidance."
        case "q_3": return "Read, listen to, or recall one interesting idea."
        case "q_4": return "Plan one small work step or ask for support."
        default: return quest.questDescription
        }
    }

    public static func mainTaskDescription(pillar: Pillar, index: Int, gentle: Bool) -> String? {
        guard let tasks = mainTasks[pillar], tasks.indices.contains(index) else { return nil }
        guard gentle else { return tasks[index] }
        return gentleMainTasks[pillar]?[index]
    }

    private static let gentleMainTasks: [Pillar: [String]] = [
        .physical: [
            "Try one comfortable wall push or imagine the movement.",
            "Try one supported sit-to-stand or a seated leg movement.",
            "Gently move your arms in a comfortable range.",
            "Try a gentle seated shoulder squeeze.",
            "Move your feet or legs in a comfortable position.",
            "Choose a restful pause or one gentle stretch.",
            "Walk, roll, or move comfortably for one minute.",
            "Try one comfortable seated posture adjustment.",
            "Move gently at your own pace for a minute.",
            "Repeat a favorite comfortable movement once.",
            "Choose a short movement break that fits your energy.",
            "Explore a new seated movement or imagine an activity.",
            "Practice one familiar movement slowly and comfortably.",
            "Choose a brief movement session with as many breaks as needed.",
            "Note one comfortable movement you would like to keep.",
        ],
        .mental: [
            "Read or listen to one sentence that interests you.",
            "Pause for one comfortable breath.",
            "Name one small goal aloud or in a note.",
            "Notice one new word or idea.",
            "Try one minute with fewer optional distractions.",
            "Return to a sentence or audio clip you enjoyed.",
            "Record one thought about something on your mind.",
            "Choose a short calming pause in a comfortable position.",
            "Give one small task a minute of attention.",
            "Listen to one interesting fact or story.",
            "Choose one calming activity for your next wind-down.",
            "Explain one simple idea aloud or in a note.",
            "Choose the next tiny step in a project.",
            "Pause one optional notification for a moment.",
            "Recall one thing you learned and one thing to explore.",
        ],
        .vitality: [
            "Notice thirst and your personal hydration guidance.",
            "Enjoy a comfortable view outdoors or through a window.",
            "Think of one accessible food you enjoy.",
            "Notice whether caffeine changes how you feel.",
            "Choose a simple reminder for your own hydration needs.",
            "Identify one small way to make rest more comfortable.",
            "Choose a meal or snack that is accessible today.",
            "Refresh in a way that feels comfortable to you.",
            "Notice one food preference without judging yourself.",
            "Spend a quiet moment with a calming view or sound.",
            "Plan one easy meal or snack for another day.",
            "Choose a brief rest or recovery pause.",
            "Try one comfortable wind-down movement or breath.",
            "Pick one manageable change that supports your needs.",
            "Name one thing that helped you feel supported.",
        ],
        .wealth: [
            "Privately note one financial question to explore.",
            "Record one idea for a skill or small project.",
            "Recall one example of work that interests you.",
            "Name a skill you already have.",
            "Describe one small project you could explore.",
            "Draft one private line for a resume or portfolio.",
            "Practice a brief introduction without sending it.",
            "Spend a minute exploring a work-related idea.",
            "Save a private example of something you made.",
            "Note one opportunity you might research later.",
            "Draft one sentence about what you could offer.",
            "Take a tiny step on a project or ask for support.",
            "Consider whether one optional follow-up would help.",
            "Practice a professional request privately.",
            "Note one work goal and a small next step.",
        ],
    ]
}
