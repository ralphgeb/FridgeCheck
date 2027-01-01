import AVFoundation
import UIKit

/// Lamlim's sounds and music are rendered offline by `art/audio.py` (marimba, kalimba, bells, darbuka, all synthesised)
/// into `Audio/sfx_*.wav` and `Audio/music.m4a`. If a file is missing, the old in-code synth is the fallback for effects.
final class Sound {
    static let shared = Sound()

    enum Effect: Hashable { case click, pick, tray, basket(Int), basketDone, win, fail, whoosh, coin, unlock }

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var next = 0
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private let stereo = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!

    /// Reads a bundled sound into a buffer in the given format (nil if it isn't there or doesn't match).
    private func load(_ name: String, _ ext: String, as f: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext),
              let file = try? AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false),
              file.processingFormat.channelCount == f.channelCount, file.processingFormat.sampleRate == f.sampleRate,
              let b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: AVAudioFrameCount(file.length)) else { return nil }
        do { try file.read(into: b) } catch { return nil }
        return b
    }
    private func fileName(_ e: Effect) -> String {
        switch e {
        case .click: return "sfx_click"
        case .pick: return "sfx_pick"
        case .tray: return "sfx_tray"
        case .basket(let n): return "sfx_basket\(min(max(n - 1, 0), 7))"
        case .basketDone: return "sfx_basketDone"
        case .win: return "sfx_win"
        case .fail: return "sfx_fail"
        case .whoosh: return "sfx_whoosh"
        case .coin: return "sfx_coin"
        case .unlock: return "sfx_unlock"
        }
    }
    private var cache: [Effect: AVAudioPCMBuffer] = [:]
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
            players.append(p)
        }
        // effects are mono; the last player is the music, in stereo
        for (i, p) in players.enumerated() {
            engine.connect(p, to: engine.mainMixerNode, format: i == players.count - 1 ? stereo : format)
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
        if let b = cache[e] { buf = b } else { buf = load(fileName(e), "wav", as: format) ?? make(e); cache[e] = buf }
        let p = players[next % (players.count - 2)]     // the last two players are for music
        next += 1
        p.volume = volume
        p.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
        if !p.isPlaying { p.play() }
    }

    // MARK: Music: a cheerful Khaleeji-style tune, composed and rendered once, then looped

    private var musicBuffer: AVAudioPCMBuffer?
    private var musicPlaying = false

    func startMusic() {
        guard started, !musicPlaying else { return }
        musicPlaying = true
        let p = players[players.count - 1]
        if let b = musicBuffer { loop(b, on: p); return }
        DispatchQueue.global(qos: .utility).async {
            let b = self.load("music", "m4a", as: self.stereo)
            DispatchQueue.main.async {
                guard let b else { return }
                self.musicBuffer = b
                if self.musicPlaying { self.loop(b, on: p) }
            }
        }
    }
    func stopMusic() {
        musicPlaying = false
        players.last?.stop()
    }
    /// Quiet while an ad plays, then back to where it was.
    func pauseMusic(_ pause: Bool) {
        guard let p = players.last else { return }
        if pause { p.pause() } else if musicPlaying { p.play() }
    }
    private func loop(_ b: AVAudioPCMBuffer, on p: AVAudioPlayerNode) {
        guard ready() else { return }
        p.stop()
        p.volume = 0.42
        p.scheduleBuffer(b, at: nil, options: .loops, completionHandler: nil)
        p.play()
    }

    /// Sixteen bars at 104 beats a minute: a qanun-like melody in Ajam (bright, major) that turns to Hijaz on A
    /// for the second half, over an oud-like bass, darbuka (doum and tek), hand claps and riq jingles.
    static func composeTune(_ sr: Double, pluck: (Double, Double, Double) -> [Float]) -> [Float] {
        let eighth = 60.0 / 104 / 2
        let bars = 16
        let n = Int(Double(bars * 8) * eighth * sr)
        var out = [Float](repeating: 0, count: n)
        func add(_ s: [Float], at t: Double, _ gain: Float) {
            let o = Int(t * sr)
            for i in s.indices { let k = (o + i) % n; out[k] += s[i] * gain }      // wraps round, so the loop is seamless
        }
        func hz(_ m: Int) -> Double { 440 * pow(2, Double(m - 69) / 12) }

        // the melody: (midi note, length in eighths); 0 is a rest
        let D4 = 62, E4 = 64, F4 = 65, Fs4 = 66, G4 = 67, A4 = 69, Bb4 = 70, B4 = 71, Cs5 = 73, D5 = 74, E5 = 76, F5 = 77
        let tune: [[(Int, Int)]] = [
            [(D4, 1), (Fs4, 1), (A4, 2), (G4, 1), (Fs4, 1), (E4, 2)],
            [(Fs4, 1), (G4, 1), (A4, 1), (B4, 1), (A4, 4)],
            [(B4, 1), (A4, 1), (G4, 1), (Fs4, 1), (G4, 1), (A4, 1), (B4, 2)],
            [(A4, 1), (G4, 1), (Fs4, 1), (E4, 1), (D4, 4)],
            [(D5, 1), (Cs5, 1), (B4, 1), (A4, 1), (B4, 2), (A4, 2)],
            [(G4, 1), (Fs4, 1), (G4, 1), (A4, 1), (Fs4, 4)],
            [(E4, 1), (Fs4, 1), (G4, 1), (A4, 1), (B4, 1), (A4, 1), (G4, 1), (Fs4, 1)],
            [(E4, 1), (D4, 1), (E4, 1), (Fs4, 1), (D4, 3), (0, 1)],
            // Hijaz on A
            [(A4, 1), (Bb4, 1), (Cs5, 2), (D5, 1), (Cs5, 1), (Bb4, 2)],
            [(A4, 1), (Bb4, 1), (Cs5, 1), (D5, 1), (E5, 4)],
            [(F5, 1), (E5, 1), (D5, 1), (Cs5, 1), (D5, 1), (E5, 1), (F5, 2)],
            [(E5, 1), (D5, 1), (Cs5, 1), (Bb4, 1), (A4, 4)],
            [(G4, 1), (A4, 1), (Bb4, 1), (Cs5, 1), (A4, 4)],
            [(Bb4, 1), (A4, 1), (G4, 1), (F4, 1), (E4, 4)],
            [(E4, 1), (F4, 1), (G4, 1), (A4, 1), (Bb4, 2), (A4, 2)],
            [(G4, 1), (Fs4, 1), (E4, 1), (Fs4, 1), (A4, 3), (0, 1)],
        ]
        let roots = [D4, A4 - 12, G4 - 12, D4, G4 - 12, D4, G4 - 12, D4,
                     A4 - 12, A4 - 12, D4, A4 - 12, G4 - 12, D4, A4 - 12, A4 - 12]
        for (bar, notes) in tune.enumerated() {
            var t = Double(bar * 8) * eighth
            for (m, len) in notes {
                if m > 0 {
                    let f = hz(m)
                    add(pluck(f, 1.3, 0.85), at: t, 0.34)
                    add(pluck(f * 2, 0.6, 0.9), at: t + 0.004, 0.08)
                    // long notes get the qanun's tremolo
                    if len >= 3 {
                        var k = 1
                        while Double(k) * eighth / 2 < Double(len) * eighth - 0.05 {
                            add(pluck(f, 0.5, 0.8), at: t + Double(k) * eighth / 2, 0.11)
                            k += 1
                        }
                    }
                }
                t += Double(len) * eighth
            }
            // the bass: root, fifth, root, octave
            let r = hz(roots[bar] - 12)
            let t0 = Double(bar * 8) * eighth
            for (step, mult, g) in [(0, 1.0, Float(0.42)), (3, 1.5, 0.3), (4, 1.0, 0.36), (6, 2.0, 0.26)] {
                add(pluck(r * mult, 1.0, 0.35), at: t0 + Double(step) * eighth, g)
            }
            // darbuka: doum . tek . doum doum tek . ; claps on 2 and 4; riq on the off-beats
            for (step, hit) in ["D", "", "T", "t", "D", "D", "T", "t"].enumerated() {
                let ts = t0 + Double(step) * eighth
                switch hit {
                case "D": add(doum(sr), at: ts, 0.5)
                case "T": add(tek(sr), at: ts, 0.32)
                case "t": add(tek(sr), at: ts, 0.14)
                default: break
                }
                if step == 2 || step == 6 { add(clap(sr), at: ts, 0.2) }
                if step % 2 == 1 { add(riq(sr), at: ts, 0.07) }
            }
        }
        let peak = out.map(abs).max() ?? 1
        return out.map { $0 * 0.9 / max(peak, 0.001) }
    }

    /// The low "doum" of a darbuka: a falling sine with a soft thump.
    private static func doum(_ sr: Double) -> [Float] {
        let n = Int(sr * 0.35)
        var ph = 0.0
        return (0..<n).map { i in
            let t = Double(i) / sr
            ph += 2 * .pi * (65 + 70 * exp(-t * 30)) / sr
            return Float(sin(ph) * exp(-t * 9) + Double.random(in: -1...1) * exp(-t * 200) * 0.2)
        }
    }
    /// The bright "tek" at the drum's rim.
    private static func tek(_ sr: Double) -> [Float] {
        let n = Int(sr * 0.08)
        var prev = 0.0
        return (0..<n).map { i in
            let t = Double(i) / sr
            let w = Double.random(in: -1...1); let hp = w - prev; prev = w
            return Float((hp * 0.5 + sin(2 * .pi * 820 * t) * 0.6) * exp(-t * 60))
        }
    }
    /// A hand clap: a few quick bursts of noise.
    private static func clap(_ sr: Double) -> [Float] {
        let n = Int(sr * 0.18)
        var prev = 0.0
        return (0..<n).map { i in
            let t = Double(i) / sr
            let w = Double.random(in: -1...1); let hp = w - prev; prev = w
            let env = t < 0.03 ? (sin(t * 2 * .pi * 100) > 0 ? 1.0 : 0.3) * exp(-t * 30) : exp(-(t - 0.03) * 22) * 0.7
            return Float(hp * env * 0.7)
        }
    }
    /// The jingles of a riq.
    private static func riq(_ sr: Double) -> [Float] {
        let n = Int(sr * 0.12)
        var prev = 0.0
        return (0..<n).map { i in
            let t = Double(i) / sr
            let w = Double.random(in: -1...1); let hp = w - prev; prev = w
            return Float(hp * (0.6 + 0.4 * sin(2 * .pi * 5200 * t)) * exp(-t * 35) * 0.6)
        }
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
