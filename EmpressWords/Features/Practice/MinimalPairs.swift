import SwiftUI

/// Two English sounds that learners often mix up, with word pairs that differ only in that sound.
struct SoundContrast: Identifiable, Hashable {
    struct Pair: Hashable {
        let a: String, ipaA: String, b: String, ipaB: String
    }

    let id: String
    let soundA: String
    let soundB: String
    let pairs: [Pair]

    var example: String { pairs.first.map { "\($0.a) · \($0.b)" } ?? "" }
    var symbols: String { "\(soundA) – \(soundB)" }

    /// First contrasts are free; the rest need Premium.
    static let freeCount = 3

    private static func p(_ a: String, _ ia: String, _ b: String, _ ib: String) -> Pair {
        Pair(a: a, ipaA: "/\(ia)/", b: b, ipaB: "/\(ib)/")
    }

    static let all: [SoundContrast] = [
        SoundContrast(id: "i-ii", soundA: "/ɪ/", soundB: "/i/", pairs: [
            p("ship", "ʃɪp", "sheep", "ʃip"), p("sit", "sɪt", "seat", "sit"), p("fill", "fɪl", "feel", "fil"),
            p("hit", "hɪt", "heat", "hit"), p("bin", "bɪn", "bean", "bin"), p("chip", "tʃɪp", "cheap", "tʃip"),
            p("fit", "fɪt", "feet", "fit"), p("still", "stɪl", "steal", "stil"), p("slip", "slɪp", "sleep", "slip"),
            p("list", "lɪst", "least", "list")]),
        SoundContrast(id: "th-t", soundA: "/θ/", soundB: "/t/", pairs: [
            p("thin", "θɪn", "tin", "tɪn"), p("three", "θri", "tree", "tri"), p("thank", "θæŋk", "tank", "tæŋk"),
            p("thought", "θɔt", "taught", "tɔt"), p("both", "boʊθ", "boat", "boʊt"), p("bath", "bæθ", "bat", "bæt"),
            p("thick", "θɪk", "tick", "tɪk"), p("through", "θru", "true", "tru"), p("math", "mæθ", "mat", "mæt"),
            p("thorn", "θɔrn", "torn", "tɔrn")]),
        SoundContrast(id: "v-w", soundA: "/v/", soundB: "/w/", pairs: [
            p("vest", "vɛst", "west", "wɛst"), p("vine", "vaɪn", "wine", "waɪn"), p("vet", "vɛt", "wet", "wɛt"),
            p("verse", "vɝs", "worse", "wɝs"), p("veil", "veɪl", "whale", "weɪl"), p("vow", "vaʊ", "wow", "waʊ"),
            p("vent", "vɛnt", "went", "wɛnt"), p("vary", "ˈvɛri", "wary", "ˈwɛri")]),
        SoundContrast(id: "th-s", soundA: "/θ/", soundB: "/s/", pairs: [
            p("think", "θɪŋk", "sink", "sɪŋk"), p("thing", "θɪŋ", "sing", "sɪŋ"), p("thick", "θɪk", "sick", "sɪk"),
            p("mouth", "maʊθ", "mouse", "maʊs"), p("path", "pæθ", "pass", "pæs"), p("worth", "wɝθ", "worse", "wɝs"),
            p("faith", "feɪθ", "face", "feɪs"), p("thumb", "θʌm", "some", "sʌm"), p("theme", "θim", "seem", "sim"),
            p("thought", "θɔt", "sought", "sɔt")]),
        SoundContrast(id: "dh-d", soundA: "/ð/", soundB: "/d/", pairs: [
            p("they", "ðeɪ", "day", "deɪ"), p("then", "ðɛn", "den", "dɛn"), p("those", "ðoʊz", "doze", "doʊz"),
            p("there", "ðɛr", "dare", "dɛr"), p("though", "ðoʊ", "dough", "doʊ"), p("breathe", "brið", "breed", "brid"),
            p("lather", "ˈlæðər", "ladder", "ˈlædər"), p("worthy", "ˈwɝði", "wordy", "ˈwɝdi")]),
        SoundContrast(id: "v-b", soundA: "/v/", soundB: "/b/", pairs: [
            p("very", "ˈvɛri", "berry", "ˈbɛri"), p("vote", "voʊt", "boat", "boʊt"), p("vest", "vɛst", "best", "bɛst"),
            p("van", "væn", "ban", "bæn"), p("curve", "kɝv", "curb", "kɝb"), p("vet", "vɛt", "bet", "bɛt"),
            p("vase", "veɪs", "base", "beɪs"), p("vat", "væt", "bat", "bæt")]),
        SoundContrast(id: "ae-e", soundA: "/æ/", soundB: "/ɛ/", pairs: [
            p("bad", "bæd", "bed", "bɛd"), p("man", "mæn", "men", "mɛn"), p("pan", "pæn", "pen", "pɛn"),
            p("sad", "sæd", "said", "sɛd"), p("bag", "bæg", "beg", "bɛg"), p("had", "hæd", "head", "hɛd"),
            p("sat", "sæt", "set", "sɛt"), p("flash", "flæʃ", "flesh", "flɛʃ"), p("land", "lænd", "lend", "lɛnd"),
            p("tan", "tæn", "ten", "tɛn")]),
        SoundContrast(id: "ae-uh", soundA: "/æ/", soundB: "/ʌ/", pairs: [
            p("cat", "kæt", "cut", "kʌt"), p("hat", "hæt", "hut", "hʌt"), p("bag", "bæg", "bug", "bʌg"),
            p("cap", "kæp", "cup", "kʌp"), p("fan", "fæn", "fun", "fʌn"), p("ran", "ræn", "run", "rʌn"),
            p("match", "mætʃ", "much", "mʌtʃ"), p("bat", "bæt", "but", "bʌt"), p("track", "træk", "truck", "trʌk"),
            p("drank", "dræŋk", "drunk", "drʌŋk")]),
        SoundContrast(id: "l-r", soundA: "/l/", soundB: "/r/", pairs: [
            p("light", "laɪt", "right", "raɪt"), p("long", "lɔŋ", "wrong", "rɔŋ"), p("lice", "laɪs", "rice", "raɪs"),
            p("fly", "flaɪ", "fry", "fraɪ"), p("glass", "glæs", "grass", "græs"), p("collect", "kəˈlɛkt", "correct", "kəˈrɛkt"),
            p("play", "pleɪ", "pray", "preɪ"), p("lock", "lɑk", "rock", "rɑk"), p("lane", "leɪn", "rain", "reɪn"),
            p("cloud", "klaʊd", "crowd", "kraʊd")]),
        SoundContrast(id: "sh-ch", soundA: "/ʃ/", soundB: "/tʃ/", pairs: [
            p("ship", "ʃɪp", "chip", "tʃɪp"), p("share", "ʃɛr", "chair", "tʃɛr"), p("wash", "wɑʃ", "watch", "wɑtʃ"),
            p("shoes", "ʃuz", "choose", "tʃuz"), p("cash", "kæʃ", "catch", "kætʃ"), p("sheep", "ʃip", "cheap", "tʃip"),
            p("shop", "ʃɑp", "chop", "tʃɑp"), p("wish", "wɪʃ", "witch", "wɪtʃ"), p("sheet", "ʃit", "cheat", "tʃit"),
            p("mash", "mæʃ", "match", "mætʃ")]),
        SoundContrast(id: "n-ng", soundA: "/n/", soundB: "/ŋ/", pairs: [
            p("thin", "θɪn", "thing", "θɪŋ"), p("sin", "sɪn", "sing", "sɪŋ"), p("ban", "bæn", "bang", "bæŋ"),
            p("ran", "ræn", "rang", "ræŋ"), p("win", "wɪn", "wing", "wɪŋ"), p("kin", "kɪn", "king", "kɪŋ"),
            p("sun", "sʌn", "sung", "sʌŋ"), p("ton", "tʌn", "tongue", "tʌŋ"), p("run", "rʌn", "rung", "rʌŋ"),
            p("fan", "fæn", "fang", "fæŋ")]),
        SoundContrast(id: "h-none", soundA: "/h/", soundB: "—", pairs: [
            p("hair", "hɛr", "air", "ɛr"), p("heat", "hit", "eat", "it"), p("hand", "hænd", "and", "ænd"),
            p("hold", "hoʊld", "old", "oʊld"), p("hear", "hɪr", "ear", "ɪr"), p("hill", "hɪl", "ill", "ɪl"),
            p("heart", "hɑrt", "art", "ɑrt"), p("high", "haɪ", "eye", "aɪ"), p("hate", "heɪt", "eight", "eɪt"),
            p("hit", "hɪt", "it", "ɪt")]),
    ]
}

/// Card on the Practice tab that opens the minimal-pairs exercises.
struct MinimalPairsCard: View {
    @EnvironmentObject private var language: LanguageStore

    var body: some View {
        NavigationLink { MinimalPairsListView() } label: {
            HStack(spacing: 14) {
                Image(systemName: "ear.fill").font(.title).foregroundStyle(Theme.background)
                    .frame(width: 52, height: 52).background(Theme.magenta, in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(language.t("pairs.title")).font(.headline).foregroundStyle(Theme.cream)
                    Text(language.t("pairs.subtitle")).font(.subheadline).foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
            }
            .cardStyle()
        }
    }
}

struct MinimalPairsListView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @State private var showPaywall = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Text(language.t("pairs.intro")).font(.subheadline).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 4)
                ForEach(Array(SoundContrast.all.enumerated()), id: \.element.id) { index, contrast in
                    let locked = index >= SoundContrast.freeCount && !store.isPremium(progress)
                    if locked {
                        Button { showPaywall = true } label: { row(contrast, locked: true) }
                    } else {
                        NavigationLink { MinimalPairsDrillView(contrast: contrast) } label: { row(contrast, locked: false) }
                    }
                }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(language.t("pairs.title"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPaywall) { PaywallView() }
    }

    private func row(_ contrast: SoundContrast, locked: Bool) -> some View {
        HStack(spacing: 16) {
            Text(contrast.symbols).font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.amber).frame(minWidth: 104, alignment: .leading)
            Text(contrast.example).font(.headline).foregroundStyle(Theme.cream)
            Spacer()
            Image(systemName: locked ? "lock.fill" : "chevron.right").foregroundStyle(Theme.muted)
        }
        .cardStyle()
    }
}

/// Ten rounds: hear one word of a pair, pick it. After each answer both words can be heard again.
struct MinimalPairsDrillView: View {
    static let rounds = 10

    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var voice: Voice
    @Environment(\.dismiss) private var dismiss

    let contrast: SoundContrast

    struct Round: Hashable {
        let pair: SoundContrast.Pair
        let saysA: Bool
        var answer: String { saysA ? pair.a : pair.b }
    }

    @State private var rounds: [Round] = []
    @State private var index = 0
    @State private var picked: String?
    @State private var results: [(round: Round, correct: Bool)] = []

    private var finished: Bool { !rounds.isEmpty && results.count == rounds.count && picked == nil }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if finished { summary } else if let round = rounds[safe: index] { drill(round) }
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(contrast.symbols)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if rounds.isEmpty { start() } }
    }

    private func start() {
        var list: [Round] = []
        while list.count < Self.rounds {
            for pair in contrast.pairs.shuffled() where list.count < Self.rounds {
                list.append(Round(pair: pair, saysA: Bool.random()))
            }
        }
        rounds = list
        index = 0
        picked = nil
        results = []
        play(rounds[0].answer)
    }

    private func play(_ text: String, slow: Bool = false) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            voice.say(text, slow: slow)
        }
    }

    @ViewBuilder private func drill(_ round: Round) -> some View {
        Text("\(index + 1) / \(rounds.count)").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.muted)
        ProgressView(value: Double(index + (picked == nil ? 0 : 1)), total: Double(rounds.count)).tint(Theme.amber)
        HStack(spacing: 18) {
            Button { voice.say(round.answer) } label: {
                Image(systemName: "speaker.wave.3.fill").font(.system(size: 40)).foregroundStyle(Theme.amber)
                    .frame(width: 96, height: 96).background(Theme.surfaceHigh, in: Circle())
            }
            .accessibilityLabel(language.t("word.listen"))
            Button { voice.say(round.answer, slow: true) } label: {
                Text("🐢").font(.system(size: 34)).frame(width: 64, height: 64).background(Theme.surfaceHigh, in: Circle())
            }
        }
        Text(language.t("quiz.whichHeard")).font(.title3).foregroundStyle(Theme.cream)
        HStack(spacing: 12) {
            option(round.pair.a, ipa: round.pair.ipaA, round: round)
            option(round.pair.b, ipa: round.pair.ipaB, round: round)
        }
        if picked != nil {
            Text(language.t("pairs.compare")).font(.footnote).foregroundStyle(Theme.muted)
            Button(language.t("common.continue")) { next() }.buttonStyle(PrimaryButtonStyle())
        }
    }

    private func option(_ text: String, ipa: String, round: Round) -> some View {
        let isAnswer = text == round.answer
        let shown = picked != nil
        let border: Color = !shown ? Theme.amber.opacity(0.3) : isAnswer ? Theme.good : (picked == text ? Theme.bad : Theme.amber.opacity(0.15))
        return Button {
            if picked == nil {
                picked = text
                let ok = text == round.answer
                results.append((round, ok))
                Feedback.play(correct: ok)
            } else {
                voice.say(text)
            }
        } label: {
            VStack(spacing: 6) {
                Text(text).font(.system(size: 28, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                    .lineLimit(1).minimumScaleFactor(0.6)
                if shown {
                    Text(ipa).font(.system(.subheadline, design: .monospaced)).foregroundStyle(Theme.muted)
                    Image(systemName: "speaker.wave.2.fill").font(.caption).foregroundStyle(Theme.amber)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            .background(shown && isAnswer ? Theme.good.opacity(0.15) : Theme.surface, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(border, lineWidth: 1.5))
        }
    }

    private func next() {
        picked = nil
        if index + 1 < rounds.count {
            index += 1
            play(rounds[index].answer)
        }
    }

    private var summary: some View {
        let right = results.filter { $0.correct }.count
        let missed = results.filter { !$0.correct }.map { $0.round.pair }
        let unique = missed.reduce(into: [SoundContrast.Pair]()) { if !$0.contains($1) { $0.append($1) } }
        return VStack(spacing: 16) {
            Text(right >= 8 ? "🎉" : "👂").font(.system(size: 60)).padding(.top, 20)
            Text(language.t("onb.result.score", right, results.count))
                .font(.system(size: 28, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                .multilineTextAlignment(.center)
            if !unique.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(language.t("pairs.missed")).font(.headline).foregroundStyle(Theme.cream)
                    ForEach(unique, id: \.self) { pair in
                        HStack(spacing: 10) {
                            pairWord(pair.a, pair.ipaA)
                            Text("·").foregroundStyle(Theme.muted)
                            pairWord(pair.b, pair.ipaB)
                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button(language.t("pairs.again")) { start() }.buttonStyle(PrimaryButtonStyle())
            Button(language.t("common.done")) { dismiss() }
                .font(.headline).foregroundStyle(Theme.muted)
        }
    }

    private func pairWord(_ text: String, _ ipa: String) -> some View {
        Button { voice.say(text) } label: {
            HStack(spacing: 6) {
                Image(systemName: "speaker.wave.2.fill").font(.caption).foregroundStyle(Theme.amber)
                Text(text).font(.headline).foregroundStyle(Theme.amber)
                Text(ipa).font(.system(.caption, design: .monospaced)).foregroundStyle(Theme.muted)
            }
        }
    }
}
