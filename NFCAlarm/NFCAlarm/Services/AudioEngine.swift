import Foundation
import AVFoundation

/// Plays the alarm sound at max volume, ignoring the silent switch by using
/// `.playback` audio session category. Supports escalation during the
/// escape countdown (volume ramps every 60s).
///
/// Per build plan §7: when the active alarm screen appears, call
/// `start(soundName:)`. To escalate during escape, call `setEscalation(step:)`
/// with a step from 1 to 5.
@MainActor
@Observable
final class AudioEngine {
    private var player: AVAudioPlayer?
    private(set) var isPlaying = false

    func start(soundName: String) {
        guard !isPlaying else { return }
        configureSession()
        playLoop(named: soundName)
        isPlaying = true
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    /// Step is clamped to 1...5. Each step adds ~5dB perceived loudness.
    func setEscalation(step: Int) {
        let s = max(1, min(5, step))
        // 1: 0.6, 2: 0.7, 3: 0.8, 4: 0.9, 5: 1.0
        let volume = 0.5 + Float(s) * 0.1
        player?.setVolume(volume, fadeDuration: 0.5)
    }

    // MARK: - Internals

    private func configureSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playback,
                mode: .default,
                options: [.duckOthers]
            )
            try session.setActive(true, options: [])
        } catch {
            // If the session can't activate, we'll still try playing; iOS will
            // route through default behavior. Surfacing a fatal error here
            // would defeat the alarm's whole job.
        }
    }

    private func playLoop(named name: String) {
        let candidates = [
            Bundle.main.url(forResource: name, withExtension: "caf"),
            Bundle.main.url(forResource: name, withExtension: "wav"),
            Bundle.main.url(forResource: name, withExtension: "m4a"),
            Bundle.main.url(forResource: name, withExtension: "mp3")
        ].compactMap { $0 }

        guard let url = candidates.first else {
            // No bundled sound — placeholder period until Ronit drops audio
            // files into Resources/Sounds. Document this in the README.
            return
        }
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.numberOfLoops = -1
            p.volume = 1.0
            p.prepareToPlay()
            p.play()
            self.player = p
        } catch {
            self.player = nil
        }
    }
}
