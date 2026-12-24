import SwiftUI

/// How to add the lock screen and home screen widgets.
struct WidgetsGuideView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @State private var open: Kind?

    enum Kind: String, Identifiable { case lock, home; var id: String { rawValue } }

    private var sample: Word? { WordBank.rotatingWord(at: Date(), levels: progress.level...progress.level) }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(language.t("widgets.title"))
                    .font(.system(size: 30, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                    .multilineTextAlignment(.center)
                Text(language.t("widgets.subtitle")).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                if let sample { preview(sample) }
                guideCard(.lock, title: language.t("widgets.lock"), icon: "lock.iphone")
                guideCard(.home, title: language.t("widgets.home"), icon: "apps.iphone")
                Text(language.t("widgets.tip")).font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            }
            .padding(20)
        }
        .screenBackground()
        .navigationTitle(language.t("tab.widgets"))
        .navigationBarTitleDisplayMode(.inline)
        .appToolbar()
        .sheet(item: $open) { kind in steps(kind) }
    }

    private func preview(_ word: Word) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                CrownMark(size: 14)
                Text(word.lvl.rawValue).font(.caption2.weight(.heavy)).foregroundStyle(Theme.muted)
            }
            Text(word.w).font(.system(size: 26, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
            Text(word.meaning(in: language.current)).font(.headline).foregroundStyle(Theme.amber)
            Text(word.ex).font(.caption).foregroundStyle(Theme.muted).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(LinearGradient(colors: [Theme.surfaceHigh, Theme.background], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 24))
    }

    private func guideCard(_ kind: Kind, title: String, icon: String) -> some View {
        Button { open = kind } label: {
            HStack(spacing: 16) {
                Image(systemName: icon).font(.system(size: 40)).foregroundStyle(Theme.amber)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title3.weight(.bold)).foregroundStyle(Theme.cream)
                    Label(language.t("widgets.how"), systemImage: "info.circle").font(.subheadline).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.amber)
            }
            .cardStyle()
        }
    }

    private func steps(_ kind: Kind) -> some View {
        let keys = kind == .lock
            ? ["widgets.lock.1", "widgets.lock.2", "widgets.lock.3", "widgets.lock.4"]
            : ["widgets.home.1", "widgets.home.2", "widgets.home.3", "widgets.home.4"]
        return NavigationStack {
            List {
                ForEach(Array(keys.enumerated()), id: \.offset) { number, key in
                    HStack(alignment: .top, spacing: 14) {
                        Text("\(number + 1)").font(.headline).foregroundStyle(Theme.background)
                            .frame(width: 30, height: 30).background(Theme.amber, in: Circle())
                        Text(language.t(key)).foregroundStyle(Theme.cream)
                    }
                    .listRowBackground(Theme.surface)
                    .padding(.vertical, 4)
                }
                Text(language.t("widgets.configure")).font(.footnote).foregroundStyle(Theme.muted)
                    .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .navigationTitle(kind == .lock ? language.t("widgets.lock") : language.t("widgets.home"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.t("common.done")) { open = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
