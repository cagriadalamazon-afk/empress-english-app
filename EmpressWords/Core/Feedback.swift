import AVFoundation
import UIKit

/// Short chime + haptic for right and wrong answers (Settings → Sounds can turn the sound off).
@MainActor
enum Feedback {
    static let soundsKey = "ee.sounds"
    private static var players: [Bool: AVAudioPlayer] = [:]

    static var soundsOn: Bool {
        UserDefaults.standard.object(forKey: soundsKey) as? Bool ?? true
    }

    static func play(correct: Bool) {
        UINotificationFeedbackGenerator().notificationOccurred(correct ? .success : .error)
        guard soundsOn, let player = player(correct) else { return }
        AudioSessionConfigurator.configure()
        try? AVAudioSession.sharedInstance().setActive(true)
        player.currentTime = 0
        player.play()
    }

    private static func player(_ correct: Bool) -> AVAudioPlayer? {
        if let cached = players[correct] { return cached }
        guard let url = Bundle.main.url(forResource: correct ? "correct" : "wrong", withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.volume = 0.8
        player.prepareToPlay()
        players[correct] = player
        return player
    }
}
