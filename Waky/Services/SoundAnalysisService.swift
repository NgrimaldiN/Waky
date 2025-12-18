import Foundation
import SoundAnalysis
import AVFoundation
import Combine

/// Service for analyzing audio and classifying sounds using Core ML
class SoundAnalysisService: NSObject, ObservableObject {
    static let shared = SoundAnalysisService()
    
    private var analyzer: SNAudioStreamAnalyzer?
    private var classificationRequest: SNClassifySoundRequest?
    private var cancellables = Set<AnyCancellable>()
    
    @Published var latestClassification: SoundClassification?
    @Published var isAnalyzing = false
    @Published var error: Error?
    
    /// Publisher for classification results
    let classificationPublisher = PassthroughSubject<SoundClassification, Never>()
    
    private override init() {
        super.init()
        setupAnalyzer()
    }
    
    /// Set up the sound analyzer with the shower classifier model
    private func setupAnalyzer() {
        do {
            // Try to load custom trained model first
            if let modelURL = Bundle.main.url(forResource: "ShowerSoundClassifier", withExtension: "mlmodelc") {
                let model = try MLModel(contentsOf: modelURL)
                classificationRequest = try SNClassifySoundRequest(mlModel: model)
            } else {
                // Fall back to Apple's built-in sound classifier for development
                // This can classify many sounds including water/rain which is similar to shower
                classificationRequest = try SNClassifySoundRequest(classifierIdentifier: .version1)
            }
        } catch {
            print("Failed to create sound classification request: \(error)")
            self.error = error
        }
    }
    
    /// Start analyzing audio from the capture service
    func startAnalyzing(audioFormat: AVAudioFormat) throws {
        guard !isAnalyzing else { return }
        guard let request = classificationRequest else {
            throw SoundAnalysisError.modelNotLoaded
        }
        
        // Create analyzer for the audio format
        analyzer = SNAudioStreamAnalyzer(format: audioFormat)
        
        // Add the classification request with ourselves as observer
        try analyzer?.add(request, withObserver: self)
        
        // Subscribe to audio buffers from capture service
        AudioCaptureService.shared.audioBufferPublisher
            .sink { [weak self] buffer in
                self?.analyzeBuffer(buffer)
            }
            .store(in: &cancellables)
        
        DispatchQueue.main.async {
            self.isAnalyzing = true
        }
    }
    
    /// Stop analyzing audio
    func stopAnalyzing() {
        if let request = classificationRequest {
            analyzer?.remove(request)
        }
        analyzer = nil
        cancellables.removeAll()
        
        DispatchQueue.main.async {
            self.isAnalyzing = false
            self.latestClassification = nil
        }
    }
    
    /// Analyze an audio buffer
    private func analyzeBuffer(_ buffer: AVAudioPCMBuffer) {
        let time = AVAudioTime(hostTime: mach_absolute_time())
        analyzer?.analyze(buffer, atAudioFramePosition: time.sampleTime)
    }
    
    /// Check if a classification identifier matches shower-like sounds
    private func isShowerLikeSound(_ identifier: String) -> Bool {
        let showerKeywords = [
            "shower", "water", "rain", "stream", "splash",
            "faucet", "spray", "running_water", "waterfall"
        ]
        let lowercased = identifier.lowercased()
        return showerKeywords.contains { lowercased.contains($0) }
    }
}

// MARK: - SNResultsObserving
extension SoundAnalysisService: SNResultsObserving {
    func request(_ request: SNRequest, didProduce result: SNResult) {
        guard let result = result as? SNClassificationResult else { return }
        
        // Find the top classification that could be a shower
        let showerRelated = result.classifications.filter { isShowerLikeSound($0.identifier) }
        
        if let topShowerResult = showerRelated.first {
            let classification = SoundClassification(
                identifier: topShowerResult.identifier,
                confidence: topShowerResult.confidence,
                timestamp: Date()
            )
            
            DispatchQueue.main.async {
                self.latestClassification = classification
                self.classificationPublisher.send(classification)
            }
        } else if let topResult = result.classifications.first {
            // Still report the top result even if not shower-related
            let classification = SoundClassification(
                identifier: topResult.identifier,
                confidence: topResult.confidence,
                timestamp: Date()
            )
            
            DispatchQueue.main.async {
                self.latestClassification = classification
                self.classificationPublisher.send(classification)
            }
        }
    }
    
    func request(_ request: SNRequest, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.error = error
        }
    }
    
    func requestDidComplete(_ request: SNRequest) {
        DispatchQueue.main.async {
            self.isAnalyzing = false
        }
    }
}

enum SoundAnalysisError: Error, LocalizedError {
    case modelNotLoaded
    case analysisSetupFailed
    
    var errorDescription: String? {
        switch self {
        case .modelNotLoaded:
            return "Sound classification model could not be loaded"
        case .analysisSetupFailed:
            return "Failed to set up audio analysis"
        }
    }
}
