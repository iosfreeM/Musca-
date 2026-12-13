import Foundation
import AVFoundation
import UIKit

final class CitySoundManager {
    static let shared = CitySoundManager()
    var isEnabled: Bool = true

    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var format: AVAudioFormat?
    private let sampleRate: Double = 44100.0

    private init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)

        let eng = AVAudioEngine()
        let node = AVAudioPlayerNode()
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        eng.attach(node)
        eng.connect(node, to: eng.mainMixerNode, format: fmt)
        if (try? eng.start()) != nil {
            self.engine = eng
            self.playerNode = node
            self.format = fmt
        }
    }

    enum SFX {
        case door
        case punch
        case crash
        case siren
        case cash
        case mission
    }

    func play(_ sfx: SFX) {
        guard isEnabled, let node = playerNode, let fmt = format, let eng = engine else { return }
        if !eng.isRunning { try? eng.start() }

        let duration: Double
        let f1: Double
        let f2: Double
        let vol: Float
        let noise: Float

        switch sfx {
        case .door:
            duration = 0.10; f1 = 160; f2 = 90; vol = 0.20; noise = 0.3
        case .punch:
            duration = 0.11; f1 = 220; f2 = 75; vol = 0.24; noise = 0.5
        case .crash:
            duration = 0.22; f1 = 130; f2 = 50; vol = 0.28; noise = 0.65
        case .siren:
            duration = 0.35; f1 = 680; f2 = 920; vol = 0.14; noise = 0.0
        case .cash:
            duration = 0.18; f1 = 880; f2 = 1320; vol = 0.18; noise = 0.0
        case .mission:
            duration = 0.45; f1 = 523.25; f2 = 1046.5; vol = 0.22; noise = 0.0
        }

        let count = AVAudioFrameCount(sampleRate * duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: count) else { return }
        buf.frameLength = count
        guard let ch = buf.floatChannelData?[0] else { return }

        var phase = 0.0
        for i in 0..<Int(count) {
            let t = Double(i) / Double(count)
            let freq = f1 + (f2 - f1) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            let env = Float(sin(Double.pi * t)) * Float(1.0 - t * 0.25)
            ch[i] = (Float(sin(phase)) * (1 - noise) + Float.random(in: -1...1) * noise) * env * vol
        }
        node.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying { node.play() }
    }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        DispatchQueue.main.async {
            let g = UIImpactFeedbackGenerator(style: style)
            g.impactOccurred()
        }
    }
}
