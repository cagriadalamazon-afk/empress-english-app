import AVFoundation
import Speech

enum AudioSessionConfigurator {
    /// One category for the whole app so the voice and the microphone never fight.
    static func configure() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default,
                                 options: [.defaultToSpeaker, .allowBluetooth, .duckOthers])
    }
}

/// US English text-to-speech for words and example sentences.
@MainActor
final class Voice: NSObject, ObservableObject {
    @Published private(set) var isSpeaking = false
    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func say(_ text: String, slow: Bool = false) {
        synthesizer.stopSpeaking(at: .immediate)
        AudioSessionConfigurator.configure()
        try? AVAudioSession.sharedInstance().setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.bestVoice
        let base = Double(AVSpeechUtteranceDefaultSpeechRate) * 0.92
        let slowRate = max(base * 0.6, Double(AVSpeechUtteranceMinimumSpeechRate) + 0.1)
        utterance.rate = Float(slow ? slowRate : base)
        synthesizer.speak(utterance)
        isSpeaking = true
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    /// The most natural installed US English voice (premium > enhanced > default).
    static let bestVoice: AVSpeechSynthesisVoice? = {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "en-US" }
        func rank(_ v: AVSpeechSynthesisVoice) -> Int {
            switch v.quality {
            case .premium: return 3
            case .enhanced: return 2
            default: return 0
            }
        }
        return voices.max { rank($0) < rank($1) } ?? AVSpeechSynthesisVoice(language: "en-US")
    }()
}

extension Voice: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.isSpeaking = synthesizer.isSpeaking }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.isSpeaking = false }
    }
}

/// Listens for one English word or short phrase and reports what it heard.
@MainActor
final class SpeechRecognizer: ObservableObject {
    enum Problem: Equatable { case permissionDenied, unavailable }

    @Published private(set) var transcript = ""
    @Published private(set) var isRecording = false
    @Published var problem: Problem?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var tapInstalled = false
    private var autoStop: Task<Void, Never>?

    func requestPermissions() async -> Bool {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard speechStatus == .authorized else { problem = .permissionDenied; return false }
        let micGranted = await AVAudioApplication.requestRecordPermission()
        guard micGranted else { problem = .permissionDenied; return false }
        return true
    }

    /// Starts listening. Stops by itself after `seconds`, or when `stop()` is called.
    func start(expecting phrase: String, seconds: Double = 3.5) async {
        guard await requestPermissions() else { return }
        guard let recognizer, recognizer.isAvailable else { problem = .unavailable; return }
        stop()
        transcript = ""
        problem = nil

        do {
            AudioSessionConfigurator.configure()
            try AVAudioSession.sharedInstance().setActive(true, options: .notifyOthersOnDeactivation)
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.taskHint = .search
            request.contextualStrings = [phrase]
            self.request = request

            let input = audioEngine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
            }
            tapInstalled = true
            audioEngine.prepare()
            try audioEngine.start()
            isRecording = true

            task = recognizer.recognitionTask(with: request) { [weak self] result, error in
                let text = result?.bestTranscription.formattedString
                let isFinal = result?.isFinal ?? false
                Task { @MainActor in
                    guard let self else { return }
                    if let text { self.transcript = text }
                    if error != nil || isFinal { self.stop() }
                }
            }
            autoStop = Task { [weak self] in
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { return }
                self?.stop()
            }
        } catch {
            problem = .unavailable
            stop()
        }
    }

    func reset() {
        stop()
        transcript = ""
        problem = nil
    }

    func stop() {
        autoStop?.cancel()
        autoStop = nil
        if audioEngine.isRunning { audioEngine.stop() }
        if tapInstalled {
            audioEngine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        request?.endAudio()
        task?.finish()
        request = nil
        task = nil
        isRecording = false
    }
}

/// Decides whether what the learner said matches the target word.
enum PronunciationCheck {
    static func normalize(_ text: String) -> String {
        let lowered = text.lowercased().folding(options: .diacriticInsensitive, locale: .init(identifier: "en_US"))
        let kept = lowered.map { $0.isLetter || $0 == " " ? $0 : " " }
        return String(kept).split(separator: " ").joined(separator: " ")
    }

    /// True when the transcript contains the target, or a word close enough to it.
    static func matches(target: String, heard: String) -> Bool {
        let t = normalize(target)
        let h = normalize(heard)
        guard !t.isEmpty, !h.isEmpty else { return false }
        if h == t || h.contains(t) { return true }
        if t.contains(" ") { return similarity(t, h) >= 0.8 }
        let tokens = h.split(separator: " ").map(String.init)
        return tokens.contains { similarity(t, $0) >= 0.8 }
    }

    /// 1 minus the edit distance divided by the longer length.
    static func similarity(_ a: String, _ b: String) -> Double {
        let x = Array(a), y = Array(b)
        if x.isEmpty || y.isEmpty { return 0 }
        var previous = Array(0...y.count)
        for i in 1...x.count {
            var current = [i] + Array(repeating: 0, count: y.count)
            for j in 1...y.count {
                let cost = x[i - 1] == y[j - 1] ? 0 : 1
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
            }
            previous = current
        }
        return 1 - Double(previous[y.count]) / Double(max(x.count, y.count))
    }
}
