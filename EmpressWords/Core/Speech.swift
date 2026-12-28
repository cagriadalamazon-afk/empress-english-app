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

/// English text-to-speech for words and example sentences.
@MainActor
final class Voice: NSObject, ObservableObject {
    @Published private(set) var isSpeaking = false
    private let synthesizer = AVSpeechSynthesizer()
    /// Increases with every request so a late, delayed utterance never plays over a newer one.
    private var request = 0
    /// Set when iOS actually begins speaking the latest utterance.
    private var started = false

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func say(_ text: String, slow: Bool = false) {
        request += 1
        let current = request
        // iOS often drops an utterance queued right after stopSpeaking(_:); wait a moment first.
        let wasBusy = synthesizer.isSpeaking || synthesizer.isPaused
        if wasBusy { synthesizer.stopSpeaking(at: .immediate) }
        Task { @MainActor in
            if wasBusy { try? await Task.sleep(for: .milliseconds(150)) }
            guard current == self.request else { return }
            self.speakNow(text, slow: slow, request: current, attempt: 0)
        }
    }

    /// Speaks, then checks that iOS really started; a dropped utterance is tried again (up to twice).
    private func speakNow(_ text: String, slow: Bool, request current: Int, attempt: Int) {
        let session = AVAudioSession.sharedInstance()
        if session.category != .playAndRecord { AudioSessionConfigurator.configure() }
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.bestVoice
        let base = Double(AVSpeechUtteranceDefaultSpeechRate) * 0.92
        let slowRate = max(base * 0.6, Double(AVSpeechUtteranceMinimumSpeechRate) + 0.1)
        utterance.rate = Float(slow ? slowRate : base)
        utterance.volume = 1
        started = false
        synthesizer.speak(utterance)
        isSpeaking = true
        guard attempt < 2 else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            guard current == self.request, !self.started else { return }
            self.synthesizer.stopSpeaking(at: .immediate)
            try? await Task.sleep(for: .milliseconds(150))
            guard current == self.request else { return }
            self.speakNow(text, slow: slow, request: current, attempt: attempt + 1)
        }
    }

    func stop() {
        request += 1
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    /// Reads a dialogue line by line, each speaker with a male or female voice.
    func sayDialogue(_ lines: [(text: String, female: Bool)]) {
        request += 1
        let current = request
        let wasBusy = synthesizer.isSpeaking || synthesizer.isPaused
        if wasBusy { synthesizer.stopSpeaking(at: .immediate) }
        Task { @MainActor in
            if wasBusy { try? await Task.sleep(for: .milliseconds(150)) }
            guard current == self.request else { return }
            let session = AVAudioSession.sharedInstance()
            if session.category != .playAndRecord { AudioSessionConfigurator.configure() }
            try? session.setActive(true)
            let rate = Float(Double(AVSpeechUtteranceDefaultSpeechRate) * 0.88)
            for line in lines {
                let utterance = AVSpeechUtterance(string: line.text)
                utterance.voice = line.female ? Self.femaleVoice : Self.maleVoice
                utterance.rate = rate
                utterance.postUtteranceDelay = 0.35
                self.synthesizer.speak(utterance)
            }
            self.isSpeaking = true
        }
    }

    /// Says one line in a given speaker's voice.
    func say(_ text: String, female: Bool) {
        sayDialogue([(text: text, female: female)])
    }

    private static func best(_ gender: AVSpeechSynthesisVoiceGender) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "en-US" && $0.gender == gender }
        func rank(_ v: AVSpeechSynthesisVoice) -> Int {
            switch v.quality {
            case .premium: return 3
            case .enhanced: return 2
            default: return 0
            }
        }
        return voices.max { rank($0) < rank($1) }
    }
    static let femaleVoice: AVSpeechSynthesisVoice? = best(.female) ?? bestVoice
    static let maleVoice: AVSpeechSynthesisVoice? = best(.male) ?? bestVoice

    /// The most natural installed American English voice (premium > enhanced > default).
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
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor in self.started = true }
    }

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
    /// Average word confidence of the final result (0–1); 0 until a final result arrives.
    @Published private(set) var confidence: Float = 0
    @Published private(set) var hasFinalResult = false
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
        confidence = 0
        hasFinalResult = false
        problem = nil

        do {
            AudioSessionConfigurator.configure()
            try AVAudioSession.sharedInstance().setActive(true, options: .notifyOthersOnDeactivation)
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            // No contextual hint: hinting the target word makes the recognizer "hear" it
            // even when it is mispronounced.
            request.taskHint = .dictation
            request.addsPunctuation = false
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
                let segments = result?.bestTranscription.segments ?? []
                let average = segments.isEmpty ? 0 : segments.map(\.confidence).reduce(0, +) / Float(segments.count)
                Task { @MainActor in
                    guard let self else { return }
                    if let text { self.transcript = text }
                    if isFinal {
                        self.confidence = average
                        self.hasFinalResult = true
                    }
                    if error != nil || isFinal {
                        if error != nil { self.hasFinalResult = true }
                        self.stop()
                    }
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
        confidence = 0
        hasFinalResult = false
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

    /// Lowest recognizer confidence we accept. Below this the word was unclear, so we ask again.
    static let minimumConfidence: Float = 0.55

    /// True only when the recognizer heard the exact word (or phrase) clearly.
    /// Speech recognition guesses real words, so this is kept strict: near-misses fail.
    static func matches(target: String, heard: String, confidence: Float? = nil) -> Bool {
        let t = normalize(target)
        let h = normalize(heard)
        guard !t.isEmpty, !h.isEmpty else { return false }
        if let confidence, confidence > 0, confidence < minimumConfidence { return false }
        let tokens = h.split(separator: " ").map(String.init)
        if t.contains(" ") {
            // A phrase must appear word for word.
            return " \(h) ".contains(" \(t) ")
        }
        if tokens.contains(t) { return true }
        // Only long words may differ by one letter (recognizer spelling, e.g. "judgement").
        guard t.count >= 9 else { return false }
        return tokens.contains { abs($0.count - t.count) <= 1 && similarity(t, $0) >= 0.9 }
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
