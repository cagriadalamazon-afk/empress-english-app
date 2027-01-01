import SwiftUI

/// A character the learner can pick for their profile card.
struct ProfileCharacter: Identifiable, Hashable {
    let id: String
    let emoji: String
    let color: Color

    static let all: [ProfileCharacter] = [
        .init(id: "fox", emoji: "🦊", color: Color(red: 0.95, green: 0.55, blue: 0.25)),
        .init(id: "panda", emoji: "🐼", color: Color(red: 0.55, green: 0.60, blue: 0.70)),
        .init(id: "lion", emoji: "🦁", color: Color(red: 0.96, green: 0.70, blue: 0.26)),
        .init(id: "owl", emoji: "🦉", color: Color(red: 0.55, green: 0.40, blue: 0.30)),
        .init(id: "cat", emoji: "🐱", color: Color(red: 0.84, green: 0.20, blue: 0.54)),
        .init(id: "dog", emoji: "🐶", color: Color(red: 0.70, green: 0.50, blue: 0.35)),
        .init(id: "koala", emoji: "🐨", color: Color(red: 0.45, green: 0.55, blue: 0.65)),
        .init(id: "frog", emoji: "🐸", color: Color(red: 0.36, green: 0.72, blue: 0.40)),
        .init(id: "penguin", emoji: "🐧", color: Color(red: 0.25, green: 0.45, blue: 0.75)),
        .init(id: "unicorn", emoji: "🦄", color: Color(red: 0.70, green: 0.45, blue: 0.90)),
        .init(id: "tiger", emoji: "🐯", color: Color(red: 0.93, green: 0.52, blue: 0.22)),
        .init(id: "rabbit", emoji: "🐰", color: Color(red: 0.90, green: 0.60, blue: 0.75)),
        .init(id: "bear", emoji: "🐻", color: Color(red: 0.60, green: 0.40, blue: 0.25)),
        .init(id: "monkey", emoji: "🐵", color: Color(red: 0.75, green: 0.55, blue: 0.35)),
        .init(id: "dragon", emoji: "🐲", color: Color(red: 0.30, green: 0.65, blue: 0.45)),
        .init(id: "robot", emoji: "🤖", color: Color(red: 0.50, green: 0.60, blue: 0.75)),
    ]

    static func find(_ id: String) -> ProfileCharacter? { all.first { $0.id == id } }
}

/// The learner's round avatar, used in the toolbar and on the profile card.
struct ProfileAvatar: View {
    let character: ProfileCharacter?
    var size: CGFloat = 36

    var body: some View {
        if let character {
            Text(character.emoji).font(.system(size: size * 0.6))
                .frame(width: size, height: size)
                .background(character.color.gradient, in: Circle())
                .overlay(Circle().stroke(Theme.amber, lineWidth: max(1.5, size / 30)))
        } else {
            CrownMark(size: size * 0.5)
                .frame(width: size, height: size)
                .background(Theme.surfaceHigh, in: Circle())
        }
    }
}

/// My profile: name, character card, progress and saved stories.
struct ProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var lessons: LessonStore
    @AppStorage("ee.profileName") private var name = ""
    @AppStorage("ee.profileCharacter") private var characterID = ""

    private let columns = [GridItem(.adaptive(minimum: 68), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    card
                    StreakSection()
                    LearningPathSection()
                    stats
                    VStack(alignment: .leading, spacing: 8) {
                        Text(language.t("profile.name")).font(.headline).foregroundStyle(Theme.cream)
                        TextField(language.t("profile.namePlaceholder"), text: $name)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .font(.title3.weight(.semibold))
                            .padding(14)
                            .background(Theme.surfaceHigh, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(Theme.cream)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(language.t("profile.character")).font(.headline).foregroundStyle(Theme.cream)
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(ProfileCharacter.all) { item in
                                Button { characterID = item.id } label: {
                                    ProfileAvatar(character: item, size: 64)
                                        .opacity(characterID.isEmpty || characterID == item.id ? 1 : 0.55)
                                        .scaleEffect(characterID == item.id ? 1.08 : 1)
                                }
                                .accessibilityLabel(item.id)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    storiesSection
                }
                .padding(20)
            }
            .screenBackground()
            .navigationTitle(language.t("profile.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.t("lesson.finish")) { dismiss() }
                }
            }
        }
    }

    /// The character card: avatar, name and level.
    private var card: some View {
        let character = ProfileCharacter.find(characterID)
        return VStack(spacing: 10) {
            ProfileAvatar(character: character, size: 110)
            Text(name.isEmpty ? language.t("profile.namePlaceholder") : name)
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundStyle(name.isEmpty ? Theme.muted : Theme.cream)
            Text(language.t("profile.levelLine", progress.levelName))
                .font(.headline).foregroundStyle(Theme.background)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Theme.amber, in: Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(LinearGradient(colors: [(character?.color ?? Theme.magenta).opacity(0.55), Theme.surface],
                                   startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Theme.amber.opacity(0.35)))
    }

    private var stats: some View {
        let stars = lessons.stars.values.reduce(0, +)
        return VStack(alignment: .leading, spacing: 10) {
            Text(language.t("profile.stats")).font(.headline).foregroundStyle(Theme.cream)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                statTile("🔥", "\(progress.visibleDayStreak())", language.t("profile.streak"))
                statTile("📚", "\(progress.knownWords.count)", language.t("profile.words"))
                statTile("🎓", "\(lessons.stars.count)", language.t("profile.lessons"))
                statTile("⭐️", "\(stars)", language.t("profile.stars"))
            }
        }
    }

    private func statTile(_ icon: String, _ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(icon).font(.title2)
            Text(value).font(.title2.weight(.heavy)).foregroundStyle(Theme.amber).monospacedDigit()
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private var storiesSection: some View {
        let saved = Lesson.all.filter { lessons.stories[$0.id] != nil }
        return VStack(alignment: .leading, spacing: 10) {
            Text(language.t("profile.stories")).font(.headline).foregroundStyle(Theme.cream)
            if saved.isEmpty {
                Text(language.t("profile.noStories")).font(.subheadline).foregroundStyle(Theme.muted)
            }
            ForEach(saved) { lesson in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("\(lesson.emoji) \(lesson.title.text(in: language.current))")
                            .font(.subheadline.weight(.bold)).foregroundStyle(Theme.amber)
                        Spacer()
                        ListenButtons(text: lessons.stories[lesson.id] ?? "")
                    }
                    Text(lessons.stories[lesson.id] ?? "").foregroundStyle(Theme.cream)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}


/// Streak, today's goal and the last 7 days of activity.
private struct StreakSection: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore

    private var days: [Date] {
        let today = Calendar.current.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: today) }
    }

    var body: some View {
        let streak = progress.visibleDayStreak()
        let today = progress.points(on: Date())
        let goal = ProgressStore.dailyGoal
        let maxPoints = max(goal, days.map { progress.points(on: $0) }.max() ?? 0)
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("🔥").font(.system(size: 40))
                        Text("\(streak)").font(.system(size: 44, weight: .heavy)).foregroundStyle(Theme.amber)
                    }
                    Text(language.t("profile.streak")).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.cream)
                    Text(language.t("profile.best", progress.bestDayStreak)).font(.caption).foregroundStyle(Theme.muted)
                    Text(progress.freezeAvailable ? language.t("profile.freezeReady") : language.t("profile.freezeUsed"))
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.amber)
                }
                Spacer()
                ZStack {
                    Circle().stroke(Theme.surfaceHigh, lineWidth: 10)
                    Circle().trim(from: 0, to: min(1, Double(today) / Double(goal)))
                        .stroke(today >= goal ? Theme.good : Theme.amber, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(min(today, 999))").font(.title3.weight(.heavy)).foregroundStyle(Theme.cream)
                        Text("/ \(goal)").font(.caption2.weight(.bold)).foregroundStyle(Theme.muted)
                    }
                }
                .frame(width: 84, height: 84)
            }
            Text(today >= goal ? language.t("profile.goalDone") : language.t("profile.goal"))
                .font(.footnote.weight(.semibold)).foregroundStyle(today >= goal ? Theme.good : Theme.muted)
            Text(language.t("profile.activity")).font(.headline).foregroundStyle(Theme.cream)
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(days, id: \.self) { day in
                    let points = progress.points(on: day)
                    VStack(spacing: 6) {
                        Text(points > 0 ? "\(points)" : "").font(.caption2.weight(.bold)).foregroundStyle(Theme.muted)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(points >= goal ? Theme.good : (points > 0 ? Theme.amber : Theme.surfaceHigh))
                            .frame(height: max(8, 90 * CGFloat(points) / CGFloat(maxPoints)))
                        Text(weekday(day)).font(.caption2.weight(.semibold))
                            .foregroundStyle(Calendar.current.isDateInToday(day) ? Theme.amber : Theme.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 130, alignment: .bottom)
        }
        .cardStyle()
    }

    private func weekday(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = language.current.locale
        formatter.setLocalizedDateFormatFromTemplate("EEEEE")
        return formatter.string(from: date)
    }
}

/// The learning path: A0 → A1 → … → C2, with the current stop and how far the learner is in it.
private struct LearningPathSection: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var lessons: LessonStore

    private enum StopState { case done, current, locked }

    private struct Stop: Identifiable {
        let id: String
        let name: String
        let state: StopState
        let detail: String?
        let share: Double
    }

    private var stops: [Stop] {
        var list: [Stop] = []
        let startLessons = Lesson.all.filter { $0.block == "A0" }
        let startDone = startLessons.filter { lessons.stars[$0.id] != nil }.count
        list.append(Stop(id: "A0", name: "A0", state: progress.isBeginner ? .current : .done,
                         detail: progress.isBeginner ? language.t("profile.pathLessons", startDone, startLessons.count) : nil,
                         share: startLessons.isEmpty ? 0 : Double(startDone) / Double(startLessons.count)))
        for level in WordLevel.allCases {
            let state: StopState
            if progress.isBeginner { state = .locked }
            else if level < progress.level { state = .done }
            else if level == progress.level { state = .current }
            else { state = .locked }
            let total = WordBank.words(levels: level...level).count
            let learned = progress.learnedCount(at: level)
            list.append(Stop(id: level.rawValue, name: level.rawValue, state: state,
                             detail: state == .current ? language.t("profile.pathWords", learned, total) : nil,
                             share: total == 0 ? 0 : Double(learned) / Double(total)))
        }
        return list
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(language.t("profile.path")).font(.headline).foregroundStyle(Theme.cream).padding(.bottom, 12)
            ForEach(Array(stops.enumerated()), id: \.element.id) { index, stop in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        node(stop)
                        if index < stops.count - 1 {
                            Rectangle().fill(stop.state == .done ? Theme.amber : Theme.surfaceHigh)
                                .frame(width: 4, height: stop.state == .current ? 44 : 22)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(stop.name) · " + language.t("level.\(stop.id.lowercased())"))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(stop.state == .locked ? Theme.muted : Theme.cream)
                        if let detail = stop.detail {
                            Text(detail).font(.caption.weight(.semibold)).foregroundStyle(Theme.amber)
                            ProgressView(value: stop.share).tint(Theme.amber)
                        }
                    }
                    .padding(.top, 10)
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func node(_ stop: Stop) -> some View {
        ZStack {
            Circle().fill(stop.state == .done ? Theme.amber : (stop.state == .current ? Theme.magenta : Theme.surfaceHigh))
            if stop.state == .done {
                Image(systemName: "checkmark").font(.headline.weight(.heavy)).foregroundStyle(Theme.background)
            } else if stop.state == .locked {
                Image(systemName: "lock.fill").font(.caption).foregroundStyle(Theme.muted)
            } else {
                Text(stop.name).font(.caption.weight(.heavy)).foregroundStyle(Theme.cream)
            }
        }
        .frame(width: 44, height: 44)
        .overlay(Circle().stroke(stop.state == .current ? Theme.amber : .clear, lineWidth: 3))
    }
}
