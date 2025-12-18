import Foundation

/// Result from sound classification analysis
struct SoundClassification: Identifiable {
    let id = UUID()
    let identifier: String
    let confidence: Double
    let timestamp: Date
    
    /// Whether this classification indicates shower sound detection
    var isShowerDetected: Bool {
        identifier.lowercased().contains("shower") && confidence >= 0.80
    }
}

/// Aggregated detection state
struct ShowerDetectionState {
    var isListening: Bool = false
    var currentConfidence: Double = 0.0
    var consecutiveDetections: Int = 0
    var isConfirmed: Bool = false
    
    /// Number of consecutive detections needed to confirm shower
    static let requiredConsecutiveDetections = 3
    
    mutating func update(with classification: SoundClassification) {
        if classification.isShowerDetected {
            consecutiveDetections += 1
            currentConfidence = classification.confidence
            
            if consecutiveDetections >= Self.requiredConsecutiveDetections {
                isConfirmed = true
            }
        } else {
            // Reset if we get a non-shower classification
            consecutiveDetections = max(0, consecutiveDetections - 1)
            currentConfidence = classification.confidence
        }
    }
    
    mutating func reset() {
        isListening = false
        currentConfidence = 0.0
        consecutiveDetections = 0
        isConfirmed = false
    }
}
