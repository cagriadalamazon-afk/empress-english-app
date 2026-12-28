import PhotosUI
import SwiftUI
import Vision
#if canImport(Translation)
import Translation
#endif

/// Camera tab: English words for things in the user's own photos.
struct PictureView: View {
    @EnvironmentObject private var language: LanguageStore

    var body: some View {
        // Point the camera at something (or pick a photo) and see the English words for it.
        PhotoWordsView()
            .padding(.top, 8)
            .screenBackground()
            .navigationTitle(language.t("tab.picture"))
            .navigationBarTitleDisplayMode(.inline)
            .appToolbar()
    }
}

// MARK: Picture cards

struct PictureCardsView: View {
    @EnvironmentObject private var language: LanguageStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: SubscriptionStore
    @EnvironmentObject private var voice: Voice

    @State private var level: WordLevel = .a1
    /// "All levels": every level at once (Everyday English starts this way).
    @State private var allLevels = false
    private var levels: ClosedRange<WordLevel> { allLevels ? WordLevel.a1 ... progress.level : level...level }
    @State private var index = 0
    @State private var flipped = false
    @State private var didSetUp = false

    /// Only words that a picture really shows.
    private var deck: [Word] { WordBank.pictureWords(levels: levels) }
    private func isLocked(_ word: Word) -> Bool { !FreeTier.allows(word.lvl) && !store.isPremium(progress) }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                levelPicker
                if let word = deck[safe: index], isLocked(word) {
                    LockedCard(message: language.t("home.locked", word.lvl.rawValue))
                } else if let word = deck[safe: index] {
                    Text(language.t("home.card", index + 1, deck.count))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    card(word)
                        .task(id: word.id) {
                            guard progress.autoPlay else { return }
                            try? await Task.sleep(for: .milliseconds(400))
                            guard !Task.isCancelled else { return }
                            voice.say(word.w)
                        }
                        .onTapGesture { withAnimation(.spring(duration: 0.45)) { flipped.toggle() } }
                        .gesture(DragGesture(minimumDistance: 30).onEnded { value in
                            if value.translation.width < -60 { move(1) } else if value.translation.width > 60 { move(-1) }
                        })
                    HStack(spacing: 14) {
                        navButton("chevron.left") { move(-1) }
                        SayItPanel(word: word)
                        navButton("chevron.right") { move(1) }
                    }
                } else {
                    EmptyLevelNote()
                }
            }
            .padding(20)
        }
        .onAppear {
            guard !didSetUp else { return }
            didSetUp = true
            let offered = WordBank.pictureLevels.filter { progress.isLevelOpen($0) }
            level = offered.contains(progress.level) ? progress.level
                : (WordBank.nearest(to: progress.level, in: offered) ?? .a1)
        }
    }

    private var levelPicker: some View {
        HStack(spacing: 6) {
            Button {
                allLevels = true; index = 0; flipped = false
            } label: {
                Text(language.t("cat.all")).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .foregroundStyle(allLevels ? Theme.background : Theme.cream)
                    .background(allLevels ? Theme.amber : Theme.surfaceHigh, in: Capsule())
            }
            ForEach(WordBank.pictureLevels.filter { progress.isLevelOpen($0) }) { item in
                Button {
                    allLevels = false; level = item; index = 0; flipped = false
                } label: {
                    Text(item.rawValue).font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .foregroundStyle(!allLevels && level == item ? Theme.background : Theme.cream)
                        .background(!allLevels && level == item ? Theme.amber : Theme.surfaceHigh, in: Capsule())
                }
            }
        }
    }

    private func card(_ word: Word) -> some View {
        ZStack {
            front(word).opacity(flipped ? 0 : 1)
            back(word).opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        .frame(maxWidth: .infinity, minHeight: 420)
        .background(
            RoundedRectangle(cornerRadius: 28)
                .fill(LinearGradient(colors: [Theme.surfaceHigh, Theme.surface], startPoint: .top, endPoint: .bottom))
        )
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Theme.amber.opacity(0.25)))
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
        .contentShape(Rectangle())
    }

    private func front(_ word: Word) -> some View {
        VStack(spacing: 14) {
            Spacer(minLength: 10)
            Text(word.p ?? word.e ?? "📖").font(.system(size: 130))
            Text(word.w).font(.system(size: 44, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
                .minimumScaleFactor(0.5).lineLimit(1)
            HStack(spacing: 12) {
                Text("/\(word.ipa)/").font(.title3.monospaced()).foregroundStyle(Theme.muted)
                ListenButtons(text: word.w)
            }
            Text(language.posLabel(word.pos)).font(.subheadline).foregroundStyle(Theme.muted)
            Spacer(minLength: 6)
            Label(language.t("picture.tapToFlip"), systemImage: "hand.tap.fill")
                .font(.footnote).foregroundStyle(Theme.muted)
        }
        .padding(24)
    }

    private func back(_ word: Word) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(word.p ?? word.e ?? "📖").font(.system(size: 44))
                Text(word.w).font(.system(size: 30, weight: .bold, design: .serif)).foregroundStyle(Theme.cream)
            }
            if language.current.hasMeanings {
                Text(word.meaning(in: language.current))
                    .font(.system(size: 28, weight: .semibold, design: .serif)).foregroundStyle(Theme.amber)
            }
            Text(word.definition(in: language.current)).foregroundStyle(Theme.cream)
            HighlightedExample(word: word, font: .body)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(24)
    }

    private func navButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.title2.weight(.bold)).foregroundStyle(Theme.amber)
                .frame(width: 44, height: 58)
        }
    }

    private func move(_ step: Int) {
        guard !deck.isEmpty else { return }
        flipped = false
        withAnimation(.easeInOut(duration: 0.2)) { index = (index + step + deck.count) % deck.count }
    }
}

// MARK: Words from your own photo

struct PhotoWordsView: View {
    enum Mode: Hashable { case objects, text }
    @EnvironmentObject private var language: LanguageStore
    @State private var mode: Mode = .objects
    @State private var text = ""
    @State private var showTextTranslation = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var labels: [String] = []
    @State private var looking = false
    @State private var showCamera = false
    @State private var openWord: Word?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("", selection: $mode) {
                    Text(language.t("picture.mode.objects")).tag(Mode.objects)
                    Text(language.t("picture.mode.text")).tag(Mode.text)
                }
                .pickerStyle(.segmented)
                .onChange(of: mode) { _, _ in
                    if let image { Task { await analyze(image) } }
                }
                if let image {
                    // A fixed-size box, so a tall or wide photo can't push the screen wider
                    // or cover the buttons and the Objects/Text switch.
                    Color.clear
                        .frame(maxWidth: .infinity).frame(height: 240)
                        .overlay(Image(uiImage: image).resizable().scaledToFill().allowsHitTesting(false))
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                        .contentShape(RoundedRectangle(cornerRadius: 22))
                } else {
                    VStack(spacing: 10) {
                        Text("📸").font(.system(size: 90))
                        Text(language.t(mode == .text ? "picture.textHint" : "picture.photoHint"))
                            .multilineTextAlignment(.center).foregroundStyle(Theme.cream)
                    }
                    .frame(maxWidth: .infinity).cardStyle()
                }
                HStack(spacing: 12) {
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Button { showCamera = true } label: {
                            Label(language.t("picture.takePhoto"), systemImage: "camera.fill")
                                .lineLimit(1).minimumScaleFactor(0.6)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(language.t("picture.choosePhoto"), systemImage: "photo.on.rectangle")
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                if looking {
                    ProgressView(language.t("picture.looking")).tint(Theme.amber).foregroundStyle(Theme.muted)
                } else if mode == .text {
                    if image != nil && text.isEmpty {
                        Text(language.t("picture.noText")).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    } else if !text.isEmpty {
                        textResult
                    }
                } else {
                    if image != nil && labels.isEmpty {
                        Text(language.t("picture.nothingFound")).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    }
                    ForEach(labels, id: \.self) { label in
                        PhotoLabelRow(label: label) { openWord = $0 }
                    }
                }
            }
            .padding(20)
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let picked = UIImage(data: data) {
                    await analyze(picked)
                }
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { picked in Task { await analyze(picked) } }.ignoresSafeArea()
        }
        .sheet(item: $openWord) { word in
            NavigationStack {
                ScrollView { VStack(spacing: 16) { WordCardView(word: word); SayItPanel(word: word) }.padding(20) }
                    .screenBackground()
            }
            .presentationDetents([.large])
        }
    }

    private func analyze(_ picked: UIImage) async {
        image = picked
        labels = []
        text = ""
        looking = true
        if mode == .text {
            text = await PhotoTextReader.text(in: picked)
        } else {
            labels = await PhotoClassifier.labels(for: picked)
        }
        looking = false
    }

    /// The text read from the photo, a whole-text translation, and the app's words found in it.
    private var textResult: some View {
        let found = PhotoTextReader.appWords(in: text)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(language.t("picture.textFound")).font(.headline).foregroundStyle(Theme.cream)
                Spacer()
                ListenButtons(text: text)
            }
            Text(text).font(.body).foregroundStyle(Theme.cream).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button { showTextTranslation = true } label: {
                Label(language.t("picture.translateAll"), systemImage: "character.bubble.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            if !found.isEmpty {
                Text(language.t("picture.wordsInText")).font(.headline).foregroundStyle(Theme.cream).padding(.top, 4)
                ForEach(found) { word in
                    Button { openWord = word } label: {
                        HStack {
                            Text(word.w).font(.headline).foregroundStyle(Theme.amber)
                            Text(word.lvl.rawValue).font(.caption2.weight(.heavy)).foregroundStyle(Theme.muted)
                            if language.current.hasMeanings {
                                Text(word.meaning(in: language.current)).font(.subheadline).foregroundStyle(Theme.cream)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.muted)
                        }
                        .padding(12)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
        }
        .cardStyle()
        .modifier(TranslationSheet(isPresented: $showTextTranslation, text: text))
    }
}

/// One thing found in the photo: the English word, its sound, and a card or a translation.
private struct PhotoLabelRow: View {
    @EnvironmentObject private var language: LanguageStore
    let label: String
    let open: (Word) -> Void
    @State private var showTranslation = false

    private var known: Word? { WordBank.all.first { $0.w.lowercased() == label.lowercased() } }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.title3.weight(.bold)).foregroundStyle(Theme.cream)
                if let known, language.current.hasMeanings {
                    Text(known.meaning(in: language.current)).foregroundStyle(Theme.amber)
                }
            }
            Spacer()
            ListenButtons(text: label)
            if let known {
                Button { open(known) } label: {
                    Image(systemName: "rectangle.portrait.on.rectangle.portrait.angled.fill")
                        .font(.title3).foregroundStyle(Theme.amber)
                }
                .accessibilityLabel(language.t("picture.inList"))
            } else if language.current.hasMeanings {
                Button { showTranslation = true } label: {
                    Image(systemName: "character.bubble.fill").font(.title3).foregroundStyle(Theme.amber)
                }
                .accessibilityLabel(language.t("picture.translate"))
            }
        }
        .cardStyle()
        .modifier(TranslationSheet(isPresented: $showTranslation, text: label))
    }
}

/// Apple's own translation sheet (iOS 17.4+); does nothing on older systems.
private struct TranslationSheet: ViewModifier {
    @Binding var isPresented: Bool
    let text: String

    func body(content: Content) -> some View {
        #if canImport(Translation)
        if #available(iOS 17.4, *) {
            content.translationPresentation(isPresented: $isPresented, text: text)
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// On-device text recognition (Vision): reads printed or clear handwritten text in a photo.
enum PhotoTextReader {
    static func text(in image: UIImage) async -> String {
        guard let cgImage = image.cgImage else { return "" }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        return await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.automaticallyDetectsLanguage = true
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
            do { try handler.perform([request]) } catch { return "" }
            let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        }.value
    }

    /// Words of the app that appear in the text (simple endings like -s, -es, -ed, -ing are matched too).
    static func appWords(in text: String, limit: Int = 40) -> [Word] {
        let byWord = Dictionary(WordBank.all.map { ($0.w.lowercased(), $0) }, uniquingKeysWith: { first, _ in first })
        var seen = Set<String>()
        var result: [Word] = []
        let tokens = text.lowercased().split { !$0.isLetter && $0 != "'" && $0 != "-" }.map(String.init)
        for token in tokens where token.count > 2 {
            var forms = [token]
            for suffix in ["ies", "es", "s", "ed", "ing", "d"] where token.hasSuffix(suffix) {
                let stem = String(token.dropLast(suffix.count))
                forms.append(suffix == "ies" ? stem + "y" : stem)
                if suffix == "ing" || suffix == "ed" { forms.append(stem + "e") }
            }
            if let word = forms.lazy.compactMap({ byWord[$0] }).first, seen.insert(word.id).inserted {
                result.append(word)
                if result.count == limit { break }
            }
        }
        return result
    }
}

/// On-device image classification (Vision): the most likely things in a photo, as English words.
enum PhotoClassifier {
    static func labels(for image: UIImage, limit: Int = 6) async -> [String] {
        guard let cgImage = image.cgImage else { return [] }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        return await Task.detached(priority: .userInitiated) {
            let request = VNClassifyImageRequest()
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
            do { try handler.perform([request]) } catch { return [] }
            let observations = request.results ?? []
            var seen = Set<String>()
            var result: [String] = []
            for observation in observations where observation.confidence > 0.15 {
                let word = observation.identifier.replacingOccurrences(of: "_", with: " ")
                if seen.insert(word).inserted { result.append(word) }
                if result.count == limit { break }
            }
            return result
        }.value
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}

/// Camera capture through UIKit.
struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onPick(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
