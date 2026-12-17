import Accelerate
import AVFoundation
import CoreMedia
import Foundation
import Observation
import ScreenCaptureKit

/// Real-time 36-band FFT audio spectrum engine using macOS ScreenCaptureKit (System Audio)
/// or AVAudioEngine (Microphone), powered by Apple's Accelerate vDSP.
@MainActor
@Observable
final class AudioSpectrumEngine {
    static let shared = AudioSpectrumEngine()

    nonisolated static let bandCount = 36

    var bands: [Double] = Array(repeating: 0.0, count: bandCount)
    var peakCaps: [Double] = Array(repeating: 0.0, count: bandCount)
    var bassEnergy: Double = 0.0
    var overallLevel: Double = 0.0
    var isCapturing: Bool = false
    var statusText: String = "Off"
    var needsSystemPermission: Bool = false

    private var stream: SCStream?
    private var streamOutput: SystemAudioStreamOutput?
    private var micEngine: AVAudioEngine?
    private var currentMode: AudioSourceMode = .systemAudio
    private var decayTimer: Timer?
    private var lastSampleDate: Date = .distantPast

    private init() {}

    func start(mode: AudioSourceMode) {
        stop()
        currentMode = mode
        needsSystemPermission = false
        statusText = "Starting \(mode.rawValue)..."

        startDecayTimer()

        switch mode {
        case .systemAudio:
            Task { await startSystemAudioCapture() }
        case .microphone:
            startMicrophoneCapture()
        }
    }

    func stop() {
        decayTimer?.invalidate()
        decayTimer = nil

        if let stream {
            Task { try? await stream.stopCapture() }
        }
        stream = nil
        streamOutput = nil

        micEngine?.inputNode.removeTap(onBus: 0)
        micEngine?.stop()
        micEngine = nil

        isCapturing = false
        statusText = "Off"
        bands = Array(repeating: 0.0, count: Self.bandCount)
        peakCaps = Array(repeating: 0.0, count: Self.bandCount)
        bassEnergy = 0.0
        overallLevel = 0.0
    }

    private func startSystemAudioCapture() async {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
            guard let display = content.displays.first else {
                statusText = "No display found for audio tap"
                return
            }

            let filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])
            let config = SCStreamConfiguration()
            config.capturesAudio = true
            config.excludesCurrentProcessAudio = true
            config.sampleRate = 48000
            config.channelCount = 2
            // Minimal video frame config so CPU overhead stays near zero
            config.width = 2
            config.height = 2
            config.minimumFrameInterval = CMTime(value: 1, timescale: 1)

            let output = SystemAudioStreamOutput { [weak self] newBands, bass, level in
                Task { @MainActor in
                    self?.applySpectrum(newBands, bass: bass, level: level)
                }
            }

            let newStream = SCStream(filter: filter, configuration: config, delegate: nil)
            let queue = DispatchQueue(label: "com.walurax.audio.fft", qos: .userInteractive)
            try newStream.addStreamOutput(output, type: .audio, sampleHandlerQueue: queue)
            try await newStream.startCapture()

            self.stream = newStream
            self.streamOutput = output
            self.isCapturing = true
            self.needsSystemPermission = false
            self.statusText = "Live • System Audio"
        } catch {
            self.isCapturing = false
            self.needsSystemPermission = true
            self.statusText = "Allow Screen & System Audio in Privacy"
        }
    }

    private func startMicrophoneCapture() {
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            statusText = "No microphone input available"
            return
        }

        let analyzer = FFTAnalyzer(bandCount: Self.bandCount)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let channelData = buffer.floatChannelData?[0] else { return }
            let frameCount = Int(buffer.frameLength)
            let samples = Array(UnsafeBufferPointer(start: channelData, count: frameCount))
            let (newBands, bass, level) = analyzer.process(samples: samples)
            Task { @MainActor in
                self?.applySpectrum(newBands, bass: bass, level: level)
            }
        }

        do {
            try engine.start()
            self.micEngine = engine
            self.isCapturing = true
            self.statusText = "Live • Microphone"
        } catch {
            self.isCapturing = false
            self.statusText = "Allow Microphone in Privacy"
        }
    }

    private func startDecayTimer() {
        decayTimer?.invalidate()
        decayTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                // Smoothly decay peak caps and settle bars if audio pauses
                let silent = Date().timeIntervalSince(self.lastSampleDate) > 0.15
                for i in 0..<Self.bandCount {
                    if silent {
                        self.bands[i] *= 0.82
                        if self.bands[i] < 0.005 { self.bands[i] = 0 }
                    }
                    self.peakCaps[i] = max(self.bands[i], self.peakCaps[i] - 0.018)
                }
                if silent {
                    self.bassEnergy *= 0.80
                    self.overallLevel *= 0.80
                }
            }
        }
    }

    private func applySpectrum(_ incoming: [Double], bass: Double, level: Double) {
        lastSampleDate = Date()
        let count = min(Self.bandCount, incoming.count)
        for i in 0..<count {
            let target = incoming[i]
            // Fast attack, smooth release
            let current = bands[i]
            let smoothed = target > current ? (current * 0.25 + target * 0.75) : (current * 0.65 + target * 0.35)
            bands[i] = smoothed
            if smoothed > peakCaps[i] {
                peakCaps[i] = smoothed
            }
        }
        bassEnergy = bass > bassEnergy ? (bassEnergy * 0.2 + bass * 0.8) : (bassEnergy * 0.7 + bass * 0.3)
        overallLevel = level > overallLevel ? (overallLevel * 0.25 + level * 0.75) : (overallLevel * 0.72 + level * 0.28)
    }
}

// MARK: - ScreenCaptureKit Audio Output Handler
private final class SystemAudioStreamOutput: NSObject, SCStreamOutput, @unchecked Sendable {
    private let analyzer = FFTAnalyzer(bandCount: AudioSpectrumEngine.bandCount)
    private let onSpectrum: @Sendable ([Double], Double, Double) -> Void

    init(onSpectrum: @escaping @Sendable ([Double], Double, Double) -> Void) {
        self.onSpectrum = onSpectrum
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio, sampleBuffer.isValid else { return }
        guard let blockBuffer = CMSampleBufferGetDataBuffer(sampleBuffer) else { return }

        var length = 0
        var dataPointer: UnsafeMutablePointer<Int8>?
        let status = CMBlockBufferGetDataPointer(blockBuffer, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: &length, dataPointerOut: &dataPointer)
        guard status == kCMBlockBufferNoErr, let dataPointer, length >= MemoryLayout<Float>.size else { return }

        let floatCount = length / MemoryLayout<Float>.size
        let samples = dataPointer.withMemoryRebound(to: Float.self, capacity: floatCount) { ptr in
            Array(UnsafeBufferPointer(start: ptr, count: min(floatCount, 2048)))
        }
        let (bands, bass, level) = analyzer.process(samples: samples)
        onSpectrum(bands, bass, level)
    }
}

// MARK: - Fast Accelerate vDSP FFT Analyzer (512-point Hann-windowed)
private final class FFTAnalyzer: @unchecked Sendable {
    private let fftSize = 512
    private let log2n: vDSP_Length = 9
    private let halfN = 256
    private let bandCount: Int
    private let fftSetup: FFTSetup
    private let window: [Float]

    init(bandCount: Int) {
        self.bandCount = bandCount
        self.fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))!
        var w = [Float](repeating: 0, count: fftSize)
        vDSP_hann_window(&w, vDSP_Length(fftSize), Int32(vDSP_HANN_NORM))
        self.window = w
    }

    deinit {
        vDSP_destroy_fftsetup(fftSetup)
    }

    func process(samples: [Float]) -> ([Double], Double, Double) {
        guard samples.count >= 64 else {
            return (Array(repeating: 0, count: bandCount), 0, 0)
        }

        var buffer = [Float](repeating: 0, count: fftSize)
        let copyCount = min(fftSize, samples.count)
        for i in 0..<copyCount {
            buffer[i] = samples[i] * window[i]
        }

        var real = [Float](repeating: 0, count: halfN)
        var imag = [Float](repeating: 0, count: halfN)
        var magnitudes = [Float](repeating: 0, count: halfN)

        real.withUnsafeMutableBufferPointer { realBuf in
            imag.withUnsafeMutableBufferPointer { imagBuf in
                var split = DSPSplitComplex(realp: realBuf.baseAddress!, imagp: imagBuf.baseAddress!)
                buffer.withUnsafeBufferPointer { bufPtr in
                    bufPtr.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: halfN) { complexPtr in
                        vDSP_ctoz(complexPtr, 2, &split, 1, vDSP_Length(halfN))
                    }
                }
                vDSP_fft_zrip(fftSetup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
                vDSP_zvmags(&split, 1, &magnitudes, 1, vDSP_Length(halfN))
            }
        }

        // Convert to logarithmic frequency bands (bins 1..180)
        var bands = [Double](repeating: 0, count: bandCount)
        let minBin = 1.0
        let maxBin = Double(min(halfN - 1, 180))

        for i in 0..<bandCount {
            let t0 = Double(i) / Double(bandCount)
            let t1 = Double(i + 1) / Double(bandCount)
            let b0 = Int(floor(minBin * pow(maxBin / minBin, t0)))
            let b1 = max(b0 + 1, Int(ceil(minBin * pow(maxBin / minBin, t1))))

            var peak: Float = 0
            for b in b0..<min(b1, halfN) {
                if magnitudes[b] > peak { peak = magnitudes[b] }
            }
            // Logarithmic perceptual scaling so quiet & loud songs both look great
            let db = log10f(1.0 + peak * 18.0) / 2.6
            // Slight treble boost so highs are lively alongside bass
            let tilt = 0.85 + (Double(i) / Double(bandCount)) * 0.55
            bands[i] = min(1.0, max(0.0, Double(db) * tilt))
        }

        let bass = (bands[0] + bands[1] + bands[2] + bands[3]) / 4.0
        let avg = bands.reduce(0, +) / Double(bandCount)
        return (bands, min(1.0, bass), min(1.0, avg))
    }
}
