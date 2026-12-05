import Foundation

public struct SenseiInfo: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let chapterNumber: Int
    public let name: String
    public let title: String
    public let quote: String
    public let accentHex: String
    public let wallpaperAsset: String?
    public let isAvailable: Bool
    public let requiresPasscode: Bool

    public init(
        id: String,
        chapterNumber: Int,
        name: String,
        title: String,
        quote: String,
        accentHex: String,
        wallpaperAsset: String?,
        isAvailable: Bool,
        requiresPasscode: Bool
    ) {
        self.id = id
        self.chapterNumber = chapterNumber
        self.name = name
        self.title = title
        self.quote = quote
        self.accentHex = accentHex
        self.wallpaperAsset = wallpaperAsset
        self.isAvailable = isAvailable
        self.requiresPasscode = requiresPasscode
    }
}

public struct CatalogExercise: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let muscleGroup: String
    public let kind: ExerciseKind
    public let difficultyRank: ExerciseRank
    public let description: String

    public init(
        id: String,
        name: String,
        muscleGroup: String,
        kind: ExerciseKind,
        difficultyRank: ExerciseRank,
        description: String
    ) {
        self.id = id
        self.name = name
        self.muscleGroup = muscleGroup
        self.kind = kind
        self.difficultyRank = difficultyRank
        self.description = description
    }
}

public struct RoutineExercise: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let exerciseID: String
    public var customName: String?
    public var sets: Int
    public var reps: Int
    public var order: Int

    public init(
        id: String = UUID().uuidString,
        exerciseID: String,
        customName: String? = nil,
        sets: Int = 3,
        reps: Int = 10,
        order: Int = 0
    ) {
        self.id = id
        self.exerciseID = exerciseID
        self.customName = customName
        self.sets = min(10, max(1, sets))
        self.reps = min(100, max(1, reps))
        self.order = order
    }
}

public struct WorkoutRoutine: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public var name: String
    public let isCustom: Bool
    public var exercises: [RoutineExercise]

    public init(id: String = UUID().uuidString, name: String, isCustom: Bool, exercises: [RoutineExercise]) {
        self.id = id
        self.name = name
        self.isCustom = isCustom
        self.exercises = exercises
    }
}

public struct BattleLogEntry: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let date: Date
    public let workoutName: String
    public let xpEarned: Int

    public init(id: String = UUID().uuidString, date: Date = Date(), workoutName: String, xpEarned: Int) {
        self.id = id
        self.date = date
        self.workoutName = workoutName
        self.xpEarned = max(0, xpEarned)
    }
}

public struct DailyCoreQuest: Identifiable, Equatable, Sendable {
    public let id: String
    public let pillar: Pillar
    public let questDescription: String
    public let xpReward: Int

    public init(id: String, pillar: Pillar, questDescription: String, xpReward: Int) {
        self.id = id
        self.pillar = pillar
        self.questDescription = questDescription
        self.xpReward = xpReward
    }
}

public struct AchievementDef: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let description: String
    public let symbolName: String
    public let accentHex: String

    public init(id: String, title: String, description: String, symbolName: String, accentHex: String) {
        self.id = id
        self.title = title
        self.description = description
        self.symbolName = symbolName
        self.accentHex = accentHex
    }

    public func isSatisfied(by state: LimitBreakState) -> Bool {
        guard let profile = state.profile else { return false }
        switch id {
        case "a_first_blood":
            return profile.pillarXP.physical > 0
        case "a_dedication":
            return profile.currentStreak >= 3
        case "a_power_over_9000":
            return profile.globalLevel >= 5
        case "a_creator":
            return !state.customWorkouts.isEmpty
        case "a_mastery":
            return profile.pillarXP.total >= 10_000 || profile.pillarXP.physical >= 10_000
        case "a_balanced_warrior":
            return Pillar.allCases.allSatisfy {
                ProgressionEngine.calculatePillarLevel(xp: profile.pillarXP[$0]) >= 5
            }
        default:
            return false
        }
    }
}

public struct SkillNode: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let description: String
    public let requiredLevel: Int
    public let requiredNodeIDs: [String]

    public init(id: String, name: String, description: String, requiredLevel: Int, requiredNodeIDs: [String]) {
        self.id = id
        self.name = name
        self.description = description
        self.requiredLevel = requiredLevel
        self.requiredNodeIDs = requiredNodeIDs
    }
}

public struct SkillTreeDef: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let accentHex: String
    public let pillar: Pillar
    public let nodes: [SkillNode]

    public init(id: String, name: String, accentHex: String, pillar: Pillar, nodes: [SkillNode]) {
        self.id = id
        self.name = name
        self.accentHex = accentHex
        self.pillar = pillar
        self.nodes = nodes
    }
}

public enum LimitBreakCatalog {
    public static let senseis: [SenseiInfo] = [
        SenseiInfo(id: "sensei_2", chapterNumber: 1, name: "Your own path", title: "Build a steady rhythm",
            quote: "Small steps count. Return when you can.", accentHex: "#ff0055", wallpaperAsset: "avatar-8",
            isAvailable: true, requiresPasscode: false),
    ]

    /// Resolve old and unknown saved IDs without overwriting the stored profile.
    public static func sensei(for id: String) -> SenseiInfo {
        senseis.first { $0.id == id } ?? senseis[0]
    }

    public static let exercises: [CatalogExercise] = [
        CatalogExercise(
            id: "ex_1",
            name: "Standard Push-up",
            muscleGroup: "Chest",
            kind: .calisthenics,
            difficultyRank: .E,
            description: "The foundation of all pushing strength. Keep your core tight."
        ),
        CatalogExercise(
            id: "ex_2",
            name: "Diamond Push-up",
            muscleGroup: "Triceps",
            kind: .calisthenics,
            difficultyRank: .D,
            description: "Hands close together under the chest. Focuses heavily on the triceps."
        ),
        CatalogExercise(
            id: "ex_3",
            name: "Pull-up",
            muscleGroup: "Back",
            kind: .calisthenics,
            difficultyRank: .C,
            description: "Pull your body up until your chin clears the bar. The ultimate back builder."
        ),
        CatalogExercise(
            id: "ex_4",
            name: "Muscle-up",
            muscleGroup: "Full Body",
            kind: .calisthenics,
            difficultyRank: .A,
            description: "Explosive pull-up transitioning into a straight bar dip."
        ),
        CatalogExercise(
            id: "ex_5",
            name: "Barbell Bench Press",
            muscleGroup: "Chest",
            kind: .gym,
            difficultyRank: .D,
            description: "Classic horizontal push for maximum pec development."
        ),
        CatalogExercise(
            id: "ex_6",
            name: "Barbell Squat",
            muscleGroup: "Legs",
            kind: .gym,
            difficultyRank: .C,
            description: "The king of all leg exercises. Go below parallel if mobility allows."
        ),
        CatalogExercise(
            id: "ex_7",
            name: "Deadlift",
            muscleGroup: "Back/Legs",
            kind: .gym,
            difficultyRank: .B,
            description: "Pick heavy stuff off the floor. Builds the entire posterior chain."
        ),
    ]

    public static func exercise(id: String) -> CatalogExercise? {
        exercises.first { $0.id == id }
    }

    public static let presetWorkouts: [WorkoutRoutine] = [
        WorkoutRoutine(
            id: "w_1",
            name: "Beginner Push Routine",
            isCustom: false,
            exercises: [
                RoutineExercise(id: "we_1", exerciseID: "ex_1", sets: 3, reps: 10, order: 1),
                RoutineExercise(id: "we_2", exerciseID: "ex_2", sets: 3, reps: 8, order: 2),
            ]
        ),
        WorkoutRoutine(
            id: "w_2",
            name: "The Iron Path (Full Body)",
            isCustom: false,
            exercises: [
                RoutineExercise(id: "we_3", exerciseID: "ex_6", sets: 4, reps: 8, order: 1),
                RoutineExercise(id: "we_4", exerciseID: "ex_5", sets: 4, reps: 8, order: 2),
                RoutineExercise(id: "we_5", exerciseID: "ex_7", sets: 3, reps: 5, order: 3),
            ]
        ),
    ]

    public static let coreQuests: [DailyCoreQuest] = [
        DailyCoreQuest(id: "q_1", pillar: .physical, questDescription: "Choose comfortable movement or a short activity you enjoy", xpReward: 50),
        DailyCoreQuest(id: "q_2", pillar: .vitality, questDescription: "Check in with your hydration needs", xpReward: 30),
        DailyCoreQuest(id: "q_3", pillar: .mental, questDescription: "Learn 1 new concept about a topic you're passionate about", xpReward: 50),
        DailyCoreQuest(id: "q_4", pillar: .wealth, questDescription: "Make time for a manageable focused work session", xpReward: 80),
    ]

    public static let mainTasks: [Pillar: [String]] = [
        .physical: [
            "Choose a comfortable pushing movement.",
            "Try a comfortable squat or supported sit-to-stand.",
            "Choose a short upper-body session.",
            "Try a comfortable pulling movement.",
            "Choose a comfortable lower-body session.",
            "Take time for gentle recovery or rest.",
            "Walk, roll, or move at a comfortable pace.",
            "Try a brief core exercise without straining.",
            "Move at a pace that lets you stay comfortable.",
            "Repeat a movement you enjoy, with breaks.",
            "Choose an activity length that suits your energy.",
            "Explore an accessible new movement.",
            "Practice a familiar movement with good control.",
            "Enjoy a manageable movement session with breaks.",
            "Reflect on a movement habit you want to keep.",
        ],
        .mental: [
            "Read or listen to a few pages of something interesting.",
            "Pause quietly for a few comfortable breaths.",
            "Write one goal and its next small step.",
            "Explore a new word or idea.",
            "Choose a short distraction-free moment.",
            "Read or listen for a manageable amount of time.",
            "Write or record a short reflection.",
            "Spend a little time on a comfortable calming practice.",
            "Try a manageable single-task focus session.",
            "Choose something interesting to learn.",
            "Make space for a calming bedtime activity.",
            "Explain one idea in your own words.",
            "Continue a focused project with breaks.",
            "Choose a short break from optional media.",
            "Reflect on something you learned and what comes next.",
        ],
        .vitality: [
            "Check in with thirst and any personal hydration guidance.",
            "Enjoy a comfortable outdoor break with suitable sun protection.",
            "Include a food you enjoy that supports your needs.",
            "Notice how caffeine affects your rest.",
            "Review your own hydration needs and routines.",
            "Make time for rest that fits your needs.",
            "Prepare or choose a nourishing meal that is accessible to you.",
            "Choose a comfortable refreshing routine.",
            "Notice a food habit without judging yourself.",
            "Spend a little time in a calming environment.",
            "Plan one accessible meal or snack.",
            "Take a comfortable rest or recovery break.",
            "Try a brief comfortable wind-down routine.",
            "Choose one manageable change to support your wellbeing.",
            "Reflect on rest, nourishment and what helped you feel supported.",
        ],
        .wealth: [
            "Review one part of your finances privately.",
            "Write one idea for a useful skill, product or service.",
            "Explore an example of work that interests you.",
            "Notice one skill you have and one you want to learn.",
            "Describe a small service or project you could explore.",
            "Update one line of a resume or portfolio privately.",
            "Draft an optional professional introduction.",
            "Spend a manageable moment learning a work-related skill.",
            "Save a private example of your work.",
            "Note one potential opportunity to research.",
            "Draft a tailored introduction at your own pace.",
            "Take one small step on a project.",
            "Review whether an optional follow-up would be useful.",
            "Practice a professional request privately.",
            "Reflect on a work goal and choose a next step.",
        ],
    ]

    public static let skillTrees: [SkillTreeDef] = [
        SkillTreeDef(
            id: "st_push",
            name: "The Push Paradigm",
            accentHex: "#ff0055",
            pillar: .physical,
            nodes: [
                SkillNode(id: "sk_pushup", name: "Standard Pushup", description: "The foundation of all pushing strength.", requiredLevel: 1, requiredNodeIDs: []),
                SkillNode(id: "sk_diamond", name: "Diamond Pushup", description: "Focuses power into the triceps and inner chest.", requiredLevel: 3, requiredNodeIDs: ["sk_pushup"]),
                SkillNode(id: "sk_archer", name: "Archer Pushup", description: "Unilateral loading to simulate one-arm pushing.", requiredLevel: 6, requiredNodeIDs: ["sk_diamond"]),
                SkillNode(id: "sk_onearm", name: "One-Arm Pushup", description: "Total mastery of terrestrial gravity.", requiredLevel: 10, requiredNodeIDs: ["sk_archer"]),
                SkillNode(id: "sk_planche", name: "Planche", description: "Defy physics. Float above the earth.", requiredLevel: 15, requiredNodeIDs: ["sk_onearm"]),
            ]
        ),
        SkillTreeDef(
            id: "st_pull",
            name: "The Pull Ascension",
            accentHex: "#ff0055",
            pillar: .physical,
            nodes: [
                SkillNode(id: "sk_pullup", name: "Standard Pullup", description: "Pull your own weight.", requiredLevel: 1, requiredNodeIDs: []),
                SkillNode(id: "sk_lsit_pullup", name: "L-Sit Pullup", description: "Engage the core while ascending.", requiredLevel: 4, requiredNodeIDs: ["sk_pullup"]),
                SkillNode(id: "sk_muscleup", name: "Muscle Up", description: "Transition from pull to push in mid-air.", requiredLevel: 8, requiredNodeIDs: ["sk_lsit_pullup"]),
                SkillNode(id: "sk_frontlever", name: "Front Lever", description: "Hold the body parallel to the ground using only lat strength.", requiredLevel: 12, requiredNodeIDs: ["sk_muscleup"]),
            ]
        ),
        SkillTreeDef(
            id: "st_mental",
            name: "The Scholar Path",
            accentHex: "#00f0ff",
            pillar: .mental,
            nodes: [
                SkillNode(id: "sk_read", name: "Novice Reader", description: "Read 1 book.", requiredLevel: 1, requiredNodeIDs: []),
                SkillNode(id: "sk_speed", name: "Speed Reading", description: "Double your ingestion rate.", requiredLevel: 5, requiredNodeIDs: ["sk_read"]),
                SkillNode(id: "sk_synthesize", name: "Thought Synthesis", description: "Combine ideas across domains.", requiredLevel: 10, requiredNodeIDs: ["sk_speed"]),
            ]
        ),
        SkillTreeDef(
            id: "st_mental_mindful",
            name: "The Mindful Practitioner",
            accentHex: "#a855f7",
            pillar: .mental,
            nodes: [
                SkillNode(id: "sk_meditate", name: "Still Water", description: "Meditate for 10 minutes continuously.", requiredLevel: 1, requiredNodeIDs: []),
                SkillNode(id: "sk_focus", name: "Deep Focus", description: "Maintain unbreakable flow state.", requiredLevel: 6, requiredNodeIDs: ["sk_meditate"]),
                SkillNode(id: "sk_ego", name: "Ego Dissolution", description: "Separate the observer from the observed.", requiredLevel: 15, requiredNodeIDs: ["sk_focus"]),
            ]
        ),
        SkillTreeDef(
            id: "st_wealth",
            name: "The Merchant Code",
            accentHex: "#ffaa00",
            pillar: .wealth,
            nodes: [
                SkillNode(id: "sk_budget", name: "Basic Budgeting", description: "Track every expense.", requiredLevel: 1, requiredNodeIDs: []),
                SkillNode(id: "sk_invest", name: "Market Investor", description: "Deploy capital for growth.", requiredLevel: 5, requiredNodeIDs: ["sk_budget"]),
                SkillNode(id: "sk_founder", name: "Empire Builder", description: "Create scalable systems.", requiredLevel: 10, requiredNodeIDs: ["sk_invest"]),
            ]
        ),
        SkillTreeDef(
            id: "st_wealth_investor",
            name: "The Asset Allocator",
            accentHex: "#ffaa00",
            pillar: .wealth,
            nodes: [
                SkillNode(id: "sk_save", name: "Emergency Fund", description: "Build a 3-month strategic reserve.", requiredLevel: 2, requiredNodeIDs: []),
                SkillNode(id: "sk_dividends", name: "Yield Farming", description: "Reinvest all continuous cash flows.", requiredLevel: 8, requiredNodeIDs: ["sk_save"]),
                SkillNode(id: "sk_compound", name: "The Eighth Wonder", description: "Master geometric progression of capital.", requiredLevel: 20, requiredNodeIDs: ["sk_dividends"]),
            ]
        ),
        SkillTreeDef(
            id: "st_vitality",
            name: "The Restorative Arts",
            accentHex: "#10b981",
            pillar: .vitality,
            nodes: [
                SkillNode(id: "sk_sleep", name: "Circadian Rhythm", description: "Wake without alarms.", requiredLevel: 1, requiredNodeIDs: []),
                SkillNode(id: "sk_fast", name: "Intermittent Fast", description: "Control your metabolic state.", requiredLevel: 5, requiredNodeIDs: ["sk_sleep"]),
                SkillNode(id: "sk_zen", name: "Unbreakable Calm", description: "Stress no longer affects you.", requiredLevel: 10, requiredNodeIDs: ["sk_fast"]),
            ]
        ),
        SkillTreeDef(
            id: "st_vitality_endurance",
            name: "The Endless Engine",
            accentHex: "#10b981",
            pillar: .vitality,
            nodes: [
                SkillNode(id: "sk_walk", name: "Constant Motion", description: "Hit 10,000 steps daily.", requiredLevel: 2, requiredNodeIDs: []),
                SkillNode(id: "sk_run", name: "The Runner's High", description: "Sustain zone 2 cardio for 45 minutes.", requiredLevel: 7, requiredNodeIDs: ["sk_walk"]),
                SkillNode(id: "sk_vo2max", name: "Aerobic Supremacy", description: "Maximize your VO2 Max limit.", requiredLevel: 14, requiredNodeIDs: ["sk_run"]),
            ]
        ),
    ]

    public static let achievements: [AchievementDef] = [
        AchievementDef(id: "a_first_blood", title: "First Blood", description: "Complete your first Physical quest or workout.", symbolName: "target", accentHex: "#ff0055"),
        AchievementDef(id: "a_dedication", title: "Iron Discipline", description: "Reach a 3-day training streak.", symbolName: "flame.fill", accentHex: "#ffaa00"),
        AchievementDef(id: "a_power_over_9000", title: "It's Over 9000!", description: "Reach Power Level 5.", symbolName: "bolt.fill", accentHex: "#00f0ff"),
        AchievementDef(id: "a_creator", title: "The Architect", description: "Forge your first custom workout routine.", symbolName: "star.fill", accentHex: "#a855f7"),
        AchievementDef(id: "a_mastery", title: "Limit Breaker", description: "Accumulate 10,000 Total XP.", symbolName: "trophy.fill", accentHex: "#ffffff"),
        AchievementDef(id: "a_balanced_warrior", title: "Balanced Warrior", description: "Reach Level 5 in all Four Pillars.", symbolName: "scalemass.fill", accentHex: "#10b981"),
    ]

    public static let workoutQuotes: [String] = [
        "Pain is just weakness leaving the body.",
        "The only bad workout is the one that didn't happen.",
        "Your body can stand almost anything. It's your mind you have to convince.",
        "Fall seven times, stand up eight.",
        "Today's pain is tomorrow's power.",
        "Discipline is choosing between what you want NOW and what you want MOST.",
        "The last three or four reps is what makes the muscle grow.",
        "Suffer the pain of discipline or suffer the pain of regret.",
        "No shortcuts. No excuses. Just results.",
        "You don't have to be extreme, just consistent.",
    ]

    public static let sageQuotes: [String] = [
        "The mind is not a vessel to be filled, but a fire to be kindled.",
        "He who has a why to live can bear almost any how.",
        "We suffer more often in imagination than in reality.",
        "It is not that we have a short time to live, but that we waste a lot of it.",
        "The happiness of your life depends upon the quality of your thoughts.",
    ]
}
