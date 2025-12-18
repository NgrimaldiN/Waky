import SwiftUI
import Combine
import AVFoundation

/// ViewModel for managing shower sound detection
@MainActor
class SoundDetectorViewModel: ObservableObject {
    @Published var detectionState = ShowerDetectionState()
    @Published var isListening = false
    @Published var audioLevel: Float = 0.0
    @Published var lastDetectedSound: String = ""
    @Published var hasPermission = false
    @Published var errorMessage: String?
    
    private let audioCapture = AudioCaptureService.shared
    private let soundAnalysis = SoundAnalysisService.shared
    private var cancellables = Set<AnyCancellable>()
    
    /// Callback when shower is confirmed
    var onShowerConfirmed: (() -> Void)?
    
    init() {
        setupBindings()
        checkPermission()
    }
    
    /// Set up bindings to services
    private func setupBindings() {
        // Bind audio level
        audioCapture.$audioLevel
            .receive(on: DispatchQueue.main)
            .assign(to: &$audioLevel)
        
        // Bind listening state
        audioCapture.$isCapturing
            .receive(on: DispatchQueue.main)
            .assign(to: &$isListening)
        
        // Handle classification results
        soundAnalysis.classificationPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] classification in
                self?.handleClassification(classification)
            }
            .store(in: &cancellables)
        
        // Handle errors
        soundAnalysis.$error
            .compactMap { $0?.localizedDescription }
            .receive(on: DispatchQueue.main)
            .assign(to: &$errorMessage)
    }
    
    /// Check microphone permission
    func checkPermission() {
        let status = AudioCaptureService.microphonePermissionStatus
        hasPermission = (status == .granted)
    }
    
    /// Request microphone permission
    func requestPermission() async {
        hasPermission = await AudioCaptureService.requestMicrophonePermission()
    }
    
    /// Start listening for shower sounds
    func startListening() {
        guard hasPermission else {
            errorMessage = "Microphone permission required"
            return
        }
        
        do {
            try audioCapture.startCapturing()
            
            // Get the audio format from input node
            if let inputNode = audioCapture.audioBufferPublisher as? AnyPublisher<AVAudioPCMBuffer, Never> {
                // We need to get the format - use a temporary subscription
            }
            
            // Start the analyzer with a standard format
            let format = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
            try soundAnalysis.startAnalyzing(audioFormat: format)
            
            detectionState.isListening = true
            
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    /// Stop listening
    func stopListening() {
        audioCapture.stopCapturing()
        soundAnalysis.stopAnalyzing()
        detectionState.reset()
    }
    
    /// Handle incoming classification
    private func handleClassification(_ classification: SoundClassification) {
        lastDetectedSound = classification.identifier
        detectionState.update(with: classification)
        
        // Check if shower confirmed
        if detectionState.isConfirmed {
            onShowerConfirmed?()
        }
    }
    
    /// Detection progress (0.0 to 1.0)
    var detectionProgress: Double {
        let required = Double(ShowerDetectionState.requiredConsecutiveDetections)
        let current = Double(detectionState.consecutiveDetections)
        return min(1.0, current / required)
    }
    
    /// Formatted confidence percentage
    var confidencePercentage: String {
        "\(Int(detectionState.currentConfidence * 100))%"
    }
}
