import AVFoundation
import Combine

/// Service for playing alarm sounds
class AlarmPlayerService: ObservableObject {
    static let shared = AlarmPlayerService()
    
    private var audioPlayer: AVAudioPlayer?
    private var volumeTimer: Timer?
    private var currentVolume: Float = 0.1
    
    @Published var isPlaying = false
    
    private init() {}
    
    /// Start playing the alarm sound
    func startAlarm(sound: AlarmSound = .radar) {
        guard !isPlaying else { return }
        
        do {
            // Configure audio session for playback
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(
                .playback,
                mode: .default,
                options: [.mixWithOthers, .duckOthers]
            )
            try audioSession.setActive(true)
            
            // Try to load the alarm sound
            if let soundURL = getSoundURL(for: sound) {
                audioPlayer = try AVAudioPlayer(contentsOf: soundURL)
            } else {
                // Use system sound as fallback
                audioPlayer = try createFallbackPlayer()
            }
            
            guard let player = audioPlayer else { return }
            
            player.numberOfLoops = -1 // Loop indefinitely
            player.volume = 0.1
            player.prepareToPlay()
            player.play()
            
            isPlaying = true
            
            // Gradually increase volume
            startVolumeRamp()
            
        } catch {
            print("Failed to play alarm: \(error)")
        }
    }
    
    /// Stop the alarm sound
    func stopAlarm() {
        volumeTimer?.invalidate()
        volumeTimer = nil
        
        audioPlayer?.stop()
        audioPlayer = nil
        
        currentVolume = 0.1
        isPlaying = false
        
        // Deactivate audio session
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    
    /// Snooze the alarm (stop for specified duration)
    func snooze(duration: TimeInterval = 300) { // 5 minutes default
        stopAlarm()
        
        // Schedule to restart after snooze duration
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            self?.startAlarm()
        }
    }
    
    /// Get URL for alarm sound
    private func getSoundURL(for sound: AlarmSound) -> URL? {
        // Try bundle resources first
        if let url = Bundle.main.url(forResource: sound.systemSoundName, withExtension: "m4a") {
            return url
        }
        if let url = Bundle.main.url(forResource: sound.systemSoundName, withExtension: "mp3") {
            return url
        }
        if let url = Bundle.main.url(forResource: sound.systemSoundName, withExtension: "wav") {
            return url
        }
        return nil
    }
    
    /// Create a fallback audio player with a generated tone
    private func createFallbackPlayer() throws -> AVAudioPlayer {
        // Generate a simple alarm tone
        let sampleRate = 44100.0
        let frequency = 880.0 // A5 note
        let duration = 1.0
        let samples = Int(sampleRate * duration)
        
        var audioData = [Float](repeating: 0, count: samples)
        
        for i in 0..<samples {
            let time = Double(i) / sampleRate
            // Create a beeping pattern
            let envelope = sin(Double.pi * time / duration) // Fade in/out
            let beep = (Int(time * 4) % 2 == 0) ? 1.0 : 0.0 // On/off pattern
            audioData[i] = Float(sin(2.0 * Double.pi * frequency * time) * envelope * beep * 0.5)
        }
        
        // Create audio buffer
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(samples))!
        buffer.frameLength = UInt32(samples)
        
        let channelData = buffer.floatChannelData![0]
        for i in 0..<samples {
            channelData[i] = audioData[i]
        }
        
        // Convert buffer to Data
        let data = Data(bytes: audioData, count: samples * MemoryLayout<Float>.size)
        
        // Write to temporary file
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("alarm_tone.wav")
        
        // Create WAV file header and data
        try createWAVFile(at: tempURL, samples: audioData, sampleRate: Int(sampleRate))
        
        return try AVAudioPlayer(contentsOf: tempURL)
    }
    
    /// Create a WAV file from audio samples
    private func createWAVFile(at url: URL, samples: [Float], sampleRate: Int) throws {
        var data = Data()
        
        // WAV header
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate * Int(numChannels) * Int(bitsPerSample) / 8)
        let blockAlign = numChannels * bitsPerSample / 8
        let dataSize = UInt32(samples.count * 2)
        let fileSize = 36 + dataSize
        
        // RIFF header
        data.append(contentsOf: "RIFF".utf8)
        data.append(contentsOf: withUnsafeBytes(of: fileSize.littleEndian) { Array($0) })
        data.append(contentsOf: "WAVE".utf8)
        
        // fmt chunk
        data.append(contentsOf: "fmt ".utf8)
        data.append(contentsOf: withUnsafeBytes(of: UInt32(16).littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) }) // PCM
        data.append(contentsOf: withUnsafeBytes(of: numChannels.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: UInt32(sampleRate).littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: byteRate.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: blockAlign.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: bitsPerSample.littleEndian) { Array($0) })
        
        // data chunk
        data.append(contentsOf: "data".utf8)
        data.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Array($0) })
        
        // Audio data (convert float to int16)
        for sample in samples {
            let intSample = Int16(max(-1, min(1, sample)) * Float(Int16.max))
            data.append(contentsOf: withUnsafeBytes(of: intSample.littleEndian) { Array($0) })
        }
        
        try data.write(to: url)
    }
    
    /// Gradually increase volume over time
    private func startVolumeRamp() {
        currentVolume = 0.1
        audioPlayer?.volume = currentVolume
        
        volumeTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
            guard let self = self, let player = self.audioPlayer else {
                timer.invalidate()
                return
            }
            
            self.currentVolume = min(1.0, self.currentVolume + 0.1)
            player.volume = self.currentVolume
            
            if self.currentVolume >= 1.0 {
                timer.invalidate()
            }
        }
    }
}
