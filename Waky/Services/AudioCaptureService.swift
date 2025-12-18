import AVFoundation
import Combine

/// Service for capturing audio from the microphone
class AudioCaptureService: ObservableObject {
    static let shared = AudioCaptureService()
    
    private var audioEngine: AVAudioEngine?
    private var inputNode: AVAudioInputNode?
    
    @Published var isCapturing = false
    @Published var audioLevel: Float = 0.0
    
    /// Publisher for audio buffers
    let audioBufferPublisher = PassthroughSubject<AVAudioPCMBuffer, Never>()
    
    private init() {}
    
    /// Configure and start the audio session
    func setupAudioSession() throws {
        let audioSession = AVAudioSession.sharedInstance()
        
        try audioSession.setCategory(
            .playAndRecord,
            mode: .measurement,
            options: [.defaultToSpeaker, .allowBluetooth, .mixWithOthers]
        )
        try audioSession.setActive(true)
    }
    
    /// Start capturing audio from the microphone
    func startCapturing() throws {
        guard !isCapturing else { return }
        
        try setupAudioSession()
        
        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else {
            throw AudioCaptureError.engineCreationFailed
        }
        
        inputNode = audioEngine.inputNode
        guard let inputNode = inputNode else {
            throw AudioCaptureError.inputNodeNotAvailable
        }
        
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        // Install tap on input node to capture audio
        inputNode.installTap(
            onBus: 0,
            bufferSize: 8192,
            format: recordingFormat
        ) { [weak self] buffer, time in
            self?.processAudioBuffer(buffer)
        }
        
        audioEngine.prepare()
        try audioEngine.start()
        
        DispatchQueue.main.async {
            self.isCapturing = true
        }
    }
    
    /// Stop capturing audio
    func stopCapturing() {
        inputNode?.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        inputNode = nil
        
        DispatchQueue.main.async {
            self.isCapturing = false
            self.audioLevel = 0.0
        }
    }
    
    /// Process incoming audio buffer
    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        // Calculate audio level for visualization
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)
        
        var sum: Float = 0
        for i in 0..<frameLength {
            sum += abs(channelData[i])
        }
        let average = sum / Float(frameLength)
        let normalizedLevel = min(1.0, average * 10)
        
        DispatchQueue.main.async {
            self.audioLevel = normalizedLevel
        }
        
        // Publish buffer for sound analysis
        audioBufferPublisher.send(buffer)
    }
    
    /// Request microphone permission
    static func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }
    
    /// Check current microphone permission status
    static var microphonePermissionStatus: AVAudioSession.RecordPermission {
        AVAudioSession.sharedInstance().recordPermission
    }
}

enum AudioCaptureError: Error, LocalizedError {
    case engineCreationFailed
    case inputNodeNotAvailable
    case permissionDenied
    
    var errorDescription: String? {
        switch self {
        case .engineCreationFailed:
            return "Failed to create audio engine"
        case .inputNodeNotAvailable:
            return "Microphone input is not available"
        case .permissionDenied:
            return "Microphone permission was denied"
        }
    }
}
