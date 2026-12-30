import AVFoundation
import UIKit

/// Every sound in Lamlim is made in code when the app starts: plucked strings tuned to the Hijaz scale
/// (an oud-like Middle Eastern sound), soft pops and wooden taps. No audio files to license.
final class Sound {
    static let shared = Sound()

    enum Effect: Hashable { case click, pick, tray, basket(Int), basketDone, win, fail, whoosh, coin, unlock }

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var next = 0
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var cache: [Effect: AVAudioPCMBuffer] = [:]
    private var musicTimer: Timer?
    private var musicStep = 0
    private var started = false

    var effectsOn: Bool { !UserDefaults.standard.bool(forKey: "soundOff") }
    var musicOn: Bool { !UserDefaults.standard.bool(forKey: "musicOff") }

    /// Hijaz on D: D E♭ F♯ G A B♭ C D (frequencies in Hz, two octaves).
    static let hijaz: [Double] = [293.66, 311.13, 369.99, 392.00, 440.00, 466.16, 523.25, 587.33,
                                  622.25, 739.99, 783.99, 880.00, 932.33, 1046.5, 1174.7]

    func start() {
        guard !started else { return }
        started = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for _ in 0..<10 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        engine.mainMixerNode.outputVolume = 0.9
        try? engine.start()
        players.forEach { $0.play() }
        if musicOn { startMusic() }
    }

    /// The engine stops after a phone call or another app takes the audio; start it again before playing.
    private func ready() -> Bool {
        if !engine.isRunning { try? AVAudioSession.sharedInstance().setActive(true); try? engine.start() }
        return engine.isRunning
    }

    func play(_ e: Effect, volume: Float = 1) {
        guard started, effectsOn, ready() else { return }
        let buf: AVAudioPCMBuffer
        if let b = cache[e] { buf = b } else { buf = make(e); cache[e] = buf }
        let p = players[next % (players.count - 2)]     // the last two players are for music
        next += 1
        p.volume = volume
        p.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
        if !p.isPlaying { p.play() }
    }

    // MARK: Music: slow, gentle plucks wandering around the Hijaz scale

    func startMusic() {
        guard started, musicTimer == nil else { return }
        musicTimer = Timer.scheduledTimer(withTimeInterval: 0.62, repeats: true) { [weak self] _ in self?.musicTick() }
    }
    func stopMusic() { musicTimer?.invalidate(); musicTimer = nil }

    private var melody = 3
    private func musicTick() {
        guard musicOn, ready() else { return }
        musicStep += 1
        let p = players[players.count - 1 - (musicStep % 2)]
        // a soft bass note on each bar, a wandering melody note most beats, rests in between
        if musicStep % 8 == 0 {
            let bass = [0, 3, 4, 0][(musicStep / 8) % 4]
            p.volume = 0.22
            p.scheduleBuffer(pluck(Self.hijaz[bass] / 2, length: 2.4, brightness: 0.35), at: nil)
        } else if Int.random(in: 0..<10) < 6 {
            melody = max(0, min(10, melody + [-2, -1, -1, 1, 1, 2, 0].randomElement()!))
            p.volume = 0.13
            p.scheduleBuffer(pluck(Self.hijaz[melody], length: 1.4, brightness: 0.5), at: nil)
        }
        if !p.isPlaying { p.play() }
    }

    // MARK: Synthesis

    private func make(_ e: Effect) -> AVAudioPCMBuffer {
        switch e {
        case .click: return tone(freqs: [1800], length: 0.035, decay: 90, noise: 0.25)
        case .pick: return pop(from: 520, to: 980, length: 0.09)
        case .tray: return wood(freq: 210, length: 0.12)
        case .basket(let n): return pluck(Self.hijaz[min(n, Self.hijaz.count - 1) + 3], length: 0.9, brightness: 0.7)
        case .basketDone: return mix([pluck(Self.hijaz[7], length: 1.2, brightness: 0.8),
                                      delayed(pluck(Self.hijaz[9], length: 1.2, brightness: 0.8), 0.07),
                                      delayed(pluck(Self.hijaz[11], length: 1.4, brightness: 0.8), 0.14),
                                      delayed(shimmer(1.0), 0.1)])
        case .win: return mix((0..<7).map { i in delayed(pluck(Self.hijaz[4 + i], length: 1.6, brightness: 0.8), Double(i) * 0.11) }
                              + [delayed(shimmer(1.6), 0.5)])
        case .fail: return mix([pluck(Self.hijaz[4] / 2, length: 1.4, brightness: 0.4),
                                delayed(pluck(Self.hijaz[2] / 2, length: 1.4, brightness: 0.4), 0.18),
                                delayed(pluck(Self.hijaz[1] / 2, length: 1.8, brightness: 0.4), 0.36)])
        case .whoosh: return noiseSweep(length: 0.28)
        case .coin: return mix([tone(freqs: [1568, 2093], length: 0.25, decay: 14, noise: 0), delayed(tone(freqs: [2093, 2637], length: 0.3, decay: 12, noise: 0), 0.06)])
        case .unlock: return mix([shimmer(1.2), pluck(Self.hijaz[7], length: 1.4, brightness: 0.9), delayed(pluck(Self.hijaz[12], length: 1.6, brightness: 0.9), 0.15)])
        }
    }

    private func buffer(_ samples: [Float]) -> AVAudioPCMBuffer {
        let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
        b.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { src in b.floatChannelData![0].update(from: src.baseAddress!, count: samples.count) }
        return b
    }
    private var sr: Double { 44_100 }

    /// Karplus–Strong plucked string: a burst of noise in a short, damped delay line. Sounds like a soft oud or harp.
    func pluck(_ freq: Double, length: Double, brightness: Double) -> AVAudioPCMBuffer { buffer(pluckSamples(freq, length: length, brightness: brightness)) }

    private func pluckSamples(_ freq: Double, length: Double, brightness: Double) -> [Float] {
        let n = Int(sr * length)
        let period = max(2, Int(sr / freq))
        var line = (0..<period).map { _ in Float.random(in: -1...1) }
        // soften the initial noise for a rounder attack
        for _ in 0..<Int((1 - brightness) * 4) {
            for i in 1..<period { line[i] = 0.5 * (line[i] + line[i - 1]) }
        }
        var out = [Float](repeating: 0, count: n)
        var idx = 0
        let damp = Float(0.996)
        for i in 0..<n {
            let a = line[idx], b = line[(idx + 1) % period]
            let v = damp * 0.5 * (a + b)
            line[idx] = v
            out[i] = a
            idx = (idx + 1) % period
        }
        let fade = Int(sr * 0.05)
        for i in 0..<min(fade, n) { out[n - 1 - i] *= Float(i) / Float(fade) }
        return out.map { $0 * 0.55 }
    }

    private func tone(freqs: [Double], length: Double, decay: Double, noise: Double) -> AVAudioPCMBuffer {
        let n = Int(sr * length)
        var out = [Float](repeating: 0, count: n)
        for i in 0..<n {
            let t = Double(i) / sr
            var v = freqs.reduce(0) { $0 + sin(2 * .pi * $1 * t) } / Double(freqs.count)
            v += noise * Double.random(in: -1...1)
            out[i] = Float(v * exp(-t * decay) * 0.5)
        }
        return buffer(out)
    }

    /// A bubbly pop: a sine sliding up quickly, like a cork.
    private func pop(from f0: Double, to f1: Double, length: Double) -> AVAudioPCMBuffer {
        let n = Int(sr * length)
        var out = [Float](repeating: 0, count: n)
        var phase = 0.0
        for i in 0..<n {
            let t = Double(i) / sr, k = t / length
            let f = f0 + (f1 - f0) * k
            phase += 2 * .pi * f / sr
            let env = min(1, t * 400) * exp(-t * 38)
            out[i] = Float(sin(phase) * env * 0.6)
        }
        return buffer(out)
    }

    /// A short wooden knock for items landing in the tray.
    private func wood(freq: Double, length: Double) -> AVAudioPCMBuffer {
        let n = Int(sr * length)
        var out = [Float](repeating: 0, count: n)
        var lp = 0.0
        for i in 0..<n {
            let t = Double(i) / sr
            lp = lp * 0.7 + Double.random(in: -1...1) * 0.3
            let v = sin(2 * .pi * freq * t) * exp(-t * 45) * 0.7 + sin(2 * .pi * freq * 2.7 * t) * exp(-t * 70) * 0.25 + lp * exp(-t * 120) * 0.5
            out[i] = Float(v * 0.6)
        }
        return buffer(out)
    }

    private func noiseSweep(length: Double) -> AVAudioPCMBuffer {
        let n = Int(sr * length)
        var out = [Float](repeating: 0, count: n)
        var lp = 0.0
        for i in 0..<n {
            let k = Double(i) / Double(n)
            let a = 0.05 + 0.5 * k
            lp = lp * (1 - a) + Double.random(in: -1...1) * a
            out[i] = Float(lp * sin(.pi * k) * 0.45)
        }
        return buffer(out)
    }

    /// Little high bells.
    private func shimmer(_ length: Double) -> AVAudioPCMBuffer {
        let n = Int(sr * length)
        var out = [Float](repeating: 0, count: n)
        for j in 0..<6 {
            let f = Self.hijaz[8 + j % 7] * 2
            let start = Int(Double(j) * 0.06 * sr)
            for i in start..<n {
                let t = Double(i - start) / sr
                out[i] += Float(sin(2 * .pi * f * t) * exp(-t * 9) * 0.08)
            }
        }
        return buffer(out)
    }

    private func delayed(_ b: AVAudioPCMBuffer, _ seconds: Double) -> AVAudioPCMBuffer {
        let pad = Int(seconds * sr)
        var s = [Float](repeating: 0, count: pad)
        s += Array(UnsafeBufferPointer(start: b.floatChannelData![0], count: Int(b.frameLength)))
        return buffer(s)
    }

    private func mix(_ bs: [AVAudioPCMBuffer]) -> AVAudioPCMBuffer {
        let n = bs.map { Int($0.frameLength) }.max() ?? 0
        var out = [Float](repeating: 0, count: n)
        for b in bs {
            let p = b.floatChannelData![0]
            for i in 0..<Int(b.frameLength) { out[i] += p[i] }
        }
        let peak = out.map(abs).max() ?? 1
        if peak > 0.95 { out = out.map { $0 * 0.95 / peak } }
        return buffer(out)
    }
}

enum Haptics {
    static var on: Bool { !UserDefaults.standard.bool(forKey: "hapticsOff") }
    static func tap() { guard on else { return }; UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func soft() { guard on else { return }; UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.8) }
    static func thud() { guard on else { return }; UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.6) }
    static func success() { guard on else { return }; UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func fail() { guard on else { return }; UINotificationFeedbackGenerator().notificationOccurred(.error) }
}
