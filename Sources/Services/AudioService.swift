import AVFoundation
import Foundation
import os

final class AudioService {
    static let shared = AudioService()

    private struct RenderState {
        var ambient: AmbientSound = .off
        var volume: Float = 0.45
        var isTimerRunning: Bool = false
        // Pink / brown / rain filter state
        var b0: Float = 0
        var b1: Float = 0
        var b2: Float = 0
        var b3: Float = 0
        var b4: Float = 0
        var b5: Float = 0
        var b6: Float = 0
        var brown: Float = 0
        var lpSlow: Float = 0
        var lpFast: Float = 0
        var lfoPhase: Double = 0
        var tickSampleCounter: Int = 0
        var rngState: UInt64 = 0x1234_5678_9ABC_DEF0
    }

    private let engine = AVAudioEngine()
    private let chimePlayer = AVAudioPlayerNode()
    private var ambientNode: AVAudioSourceNode?
    private let stateLock = OSAllocatedUnfairLock(initialState: RenderState())
    private let sampleRate: Double = 44100.0
    private var isEngineConfigured = false

    private init() {}

    private func configureSessionAndEngineIfNeeded() {
        guard !isEngineConfigured else {
            if !engine.isRunning {
                try? engine.start()
            }
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Best-effort session setup
        }

        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
            return
        }

        let lock = self.stateLock
        let rate = self.sampleRate

        let source = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let ptr = abl.first?.mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }

            lock.withLock { st in
                let kind = st.ambient
                let vol = st.volume
                if kind == .off {
                    for i in 0..<Int(frameCount) {
                        ptr[i] = 0
                    }
                    return
                }

                for i in 0..<Int(frameCount) {
                    // Fast lock-free xorshift64* PRNG
                    st.rngState ^= st.rngState >> 12
                    st.rngState ^= st.rngState << 25
                    st.rngState ^= st.rngState >> 27
                    let randU64 = st.rngState &* 0x2545_F491_4F6C_DD1D
                    let white = (Float(randU64 & 0xFFFF) / 32768.0) - 1.0

                    var sample: Float = 0

                    switch kind {
                    case .off:
                        sample = 0

                    case .warm:
                        st.brown = (st.brown + 0.022 * white) / 1.022
                        st.lpSlow += 0.04 * (st.brown - st.lpSlow)
                        sample = st.lpSlow * 2.2

                    case .rain:
                        st.b0 = 0.99886 * st.b0 + white * 0.0555179
                        st.b1 = 0.99332 * st.b1 + white * 0.0750759
                        st.b2 = 0.96900 * st.b2 + white * 0.1538520
                        st.b3 = 0.86650 * st.b3 + white * 0.3104856
                        st.b4 = 0.55000 * st.b4 + white * 0.5329522
                        st.b5 = -0.7616 * st.b5 - white * 0.0168980
                        let pink = (st.b0 + st.b1 + st.b2 + st.b3 + st.b4 + st.b5 + st.b6 + white * 0.5362) * 0.055
                        st.b6 = white * 0.115926
                        // Bandpass-like rain texture
                        st.lpFast += 0.24 * (pink - st.lpFast)
                        st.lpSlow += 0.025 * (pink - st.lpSlow)
                        sample = (st.lpFast - st.lpSlow) * 1.8

                    case .breeze:
                        st.b0 = 0.99886 * st.b0 + white * 0.0555179
                        st.b1 = 0.99332 * st.b1 + white * 0.0750759
                        st.b2 = 0.96900 * st.b2 + white * 0.1538520
                        let softPink = (st.b0 + st.b1 + st.b2 + white * 0.25) * 0.08
                        st.lfoPhase += (2.0 * Double.pi * 0.14) / rate
                        if st.lfoPhase > 2.0 * Double.pi { st.lfoPhase -= 2.0 * Double.pi }
                        let lfo = Float(0.65 + 0.35 * sin(st.lfoPhase))
                        st.lpSlow += 0.06 * (softPink - st.lpSlow)
                        sample = st.lpSlow * lfo * 1.4

                    case .tick:
                        if st.isTimerRunning {
                            let pos = st.tickSampleCounter % Int(rate)
                            st.tickSampleCounter += 1
                            if pos < 660 {
                                let t = Float(pos) / Float(rate)
                                let env = expf(-t * 140.0)
                                sample = sinf(2.0 * Float.pi * 920.0 * t) * env * 0.55
                            }
                        } else {
                            st.tickSampleCounter = 0
                        }
                    }

                    ptr[i] = max(-0.85, min(0.85, sample * vol * 0.45))
                }
            }
            return noErr
        }

        ambientNode = source
        engine.attach(source)
        engine.attach(chimePlayer)
        engine.connect(source, to: engine.mainMixerNode, format: format)
        engine.connect(chimePlayer, to: engine.mainMixerNode, format: format)

        do {
            try engine.start()
            isEngineConfigured = true
        } catch {
            // Audio engine unavailable (e.g. simulator edge case)
        }
    }

    func setAmbient(_ sound: AmbientSound, volume: Double, isTimerRunning: Bool) {
        stateLock.withLock { st in
            st.ambient = sound
            st.volume = Float(volume)
            st.isTimerRunning = isTimerRunning
        }
        if sound != .off {
            configureSessionAndEngineIfNeeded()
        }
    }

    func updateVolume(_ volume: Double) {
        stateLock.withLock { st in
            st.volume = Float(volume)
        }
    }

    func updateTimerRunning(_ running: Bool) {
        stateLock.withLock { st in
            st.isTimerRunning = running
        }
    }

    func playChime(_ sound: ChimeSound) {
        guard sound != .none else { return }
        configureSessionAndEngineIfNeeded()
        guard isEngineConfigured,
              let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
            return
        }

        let durationSeconds: Double = (sound == .bell) ? 2.6 : 2.0
        let frameCount = AVAudioFrameCount(sampleRate * durationSeconds)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return }

        for i in 0..<Int(frameCount) {
            channel[i] = 0
        }

        func mixTone(freq: Double, start: Double, dur: Double, amp: Float, triangle: Bool = false) {
            let startIdx = Int(start * sampleRate)
            let endIdx = min(Int(frameCount), Int((start + dur) * sampleRate))
            guard endIdx > startIdx else { return }
            for i in startIdx..<endIdx {
                let t = Double(i - startIdx) / sampleRate
                let attack = min(1.0, t / 0.015)
                let decay = exp(-t * (4.2 / max(0.3, dur)))
                let env = Float(attack * decay)
                let phase = 2.0 * Double.pi * freq * t
                let raw: Float
                if triangle {
                    raw = Float((2.0 / Double.pi) * asin(sin(phase)))
                } else {
                    raw = Float(sin(phase))
                }
                channel[i] += raw * env * amp
            }
        }

        switch sound {
        case .chime:
            mixTone(freq: 523.25, start: 0.00, dur: 1.2, amp: 0.24)
            mixTone(freq: 659.25, start: 0.16, dur: 1.3, amp: 0.22)
            mixTone(freq: 783.99, start: 0.32, dur: 1.5, amp: 0.20)
            mixTone(freq: 1046.5, start: 0.48, dur: 1.5, amp: 0.16)
        case .marimba:
            mixTone(freq: 587.33, start: 0.00, dur: 0.45, amp: 0.28, triangle: true)
            mixTone(freq: 880.00, start: 0.16, dur: 0.55, amp: 0.25, triangle: true)
            mixTone(freq: 1174.66, start: 0.32, dur: 0.85, amp: 0.22, triangle: true)
        case .bell:
            mixTone(freq: 432.0, start: 0.0, dur: 2.5, amp: 0.25)
            mixTone(freq: 864.0, start: 0.0, dur: 2.0, amp: 0.09)
            mixTone(freq: 1296.0, start: 0.0, dur: 1.4, amp: 0.04)
        case .none:
            break
        }

        chimePlayer.stop()
        chimePlayer.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !chimePlayer.isPlaying {
            chimePlayer.play()
        }
    }
}
