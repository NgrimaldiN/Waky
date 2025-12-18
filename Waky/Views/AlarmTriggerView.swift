import SwiftUI

/// Full-screen view shown when alarm is triggered - requires shower sound to dismiss
struct AlarmTriggerView: View {
    @EnvironmentObject var alarmViewModel: AlarmViewModel
    @EnvironmentObject var soundDetector: SoundDetectorViewModel
    
    @State private var pulseAnimation = false
    @State private var waveOffset: CGFloat = 0
    @State private var showSuccess = false
    
    var body: some View {
        ZStack {
            // Animated gradient background
            animatedBackground
            
            // Water droplet particles
            WaterParticlesView()
            
            VStack(spacing: 32) {
                Spacer()
                
                // Shower icon with pulse
                showerIcon
                
                // Time display
                timeDisplay
                
                // Status text
                statusSection
                
                Spacer()
                
                // Detection progress
                detectionProgressSection
                
                Spacer()
                
                // Snooze button
                if alarmViewModel.snoozesRemaining > 0 {
                    snoozeButton
                }
                
                Spacer()
            }
            .padding()
            
            // Success overlay
            if showSuccess {
                successOverlay
            }
        }
        .onAppear {
            startAnimations()
            setupSoundDetection()
        }
        .onDisappear {
            soundDetector.stopListening()
        }
    }
    
    // MARK: - Background
    
    private var animatedBackground: some View {
        ZStack {
            // Base gradient
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.1, blue: 0.2),
                    Color(red: 0.1, green: 0.15, blue: 0.3),
                    Color(red: 0.05, green: 0.1, blue: 0.25)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Animated wave effect
            WaveShape(offset: waveOffset)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.cyan.opacity(0.1),
                            Color.blue.opacity(0.05)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .offset(y: 200)
            
            WaveShape(offset: waveOffset + 0.5)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.cyan.opacity(0.05),
                            Color.purple.opacity(0.05)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .offset(y: 250)
        }
        .ignoresSafeArea()
    }
    
    // MARK: - Shower Icon
    
    private var showerIcon: some View {
        ZStack {
            // Outer pulse rings
            ForEach(0..<3) { i in
                Circle()
                    .stroke(Color.cyan.opacity(0.3 - Double(i) * 0.1), lineWidth: 2)
                    .frame(width: 140 + CGFloat(i) * 30, height: 140 + CGFloat(i) * 30)
                    .scaleEffect(pulseAnimation ? 1.2 : 1.0)
                    .opacity(pulseAnimation ? 0 : 1)
                    .animation(
                        .easeOut(duration: 1.5)
                        .repeatForever(autoreverses: false)
                        .delay(Double(i) * 0.3),
                        value: pulseAnimation
                    )
            }
            
            // Main icon circle
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.cyan, Color.blue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 120, height: 120)
                .shadow(color: .cyan.opacity(0.5), radius: 20)
            
            Image(systemName: "shower.fill")
                .font(.system(size: 50))
                .foregroundColor(.white)
        }
    }
    
    // MARK: - Time Display
    
    private var timeDisplay: some View {
        VStack(spacing: 8) {
            Text(currentTimeString)
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            if let alarm = alarmViewModel.triggeredAlarm {
                Text(alarm.label)
                    .font(.title3)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }
    
    // MARK: - Status Section
    
    private var statusSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "mic.fill")
                    .foregroundColor(soundDetector.isListening ? .green : .orange)
                
                Text(soundDetector.isListening ? "Listening for shower..." : "Starting microphone...")
                    .font(.headline)
                    .foregroundColor(.white)
            }
            
            if !soundDetector.lastDetectedSound.isEmpty {
                Text("Detected: \(soundDetector.lastDetectedSound)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }
            
            // Audio level indicator
            AudioLevelIndicator(level: soundDetector.audioLevel)
                .frame(height: 40)
                .padding(.horizontal, 40)
        }
    }
    
    // MARK: - Detection Progress
    
    private var detectionProgressSection: some View {
        VStack(spacing: 16) {
            Text("Turn on your shower to stop the alarm!")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
                    
                    // Progress
                    RoundedRectangle(cornerRadius: 10)
                        .fill(
                            LinearGradient(
                                colors: [.cyan, .green],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * soundDetector.detectionProgress)
                        .animation(.easeOut(duration: 0.3), value: soundDetector.detectionProgress)
                }
            }
            .frame(height: 20)
            .padding(.horizontal, 40)
            
            // Confidence percentage
            HStack {
                Text("Detection: \(soundDetector.confidencePercentage)")
                    .font(.caption)
                    .foregroundColor(.cyan)
                
                Spacer()
                
                Text("\(soundDetector.detectionState.consecutiveDetections)/\(ShowerDetectionState.requiredConsecutiveDetections) confirmed")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding(.horizontal, 40)
        }
    }
    
    // MARK: - Snooze Button
    
    private var snoozeButton: some View {
        Button {
            alarmViewModel.snoozeAlarm()
        } label: {
            HStack {
                Image(systemName: "moon.zzz.fill")
                Text("Snooze 5 min (\(alarmViewModel.snoozesRemaining) left)")
            }
            .font(.headline)
            .foregroundColor(.white.opacity(0.8))
            .padding(.horizontal, 32)
            .padding(.vertical, 16)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.1))
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
            )
        }
    }
    
    // MARK: - Success Overlay
    
    private var successOverlay: some View {
        ZStack {
            Color.black.opacity(0.8)
            
            VStack(spacing: 24) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.green)
                
                Text("Shower Detected!")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Good morning! Have a great day! 🚿")
                    .font(.headline)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .ignoresSafeArea()
        .transition(.opacity)
    }
    
    // MARK: - Helpers
    
    private var currentTimeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: Date())
    }
    
    private func startAnimations() {
        pulseAnimation = true
        
        // Wave animation
        withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) {
            waveOffset = 1
        }
    }
    
    private func setupSoundDetection() {
        Task {
            await soundDetector.requestPermission()
            soundDetector.startListening()
            
            // Set up callback for shower detection
            soundDetector.onShowerConfirmed = {
                withAnimation {
                    showSuccess = true
                }
                
                // Dismiss after showing success message
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    alarmViewModel.dismissAlarm()
                }
            }
        }
    }
}

// MARK: - Wave Shape

struct WaveShape: Shape {
    var offset: CGFloat
    
    var animatableData: CGFloat {
        get { offset }
        set { offset = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        let midHeight = height * 0.5
        let wavelength = width / 2
        
        path.move(to: CGPoint(x: 0, y: height))
        path.addLine(to: CGPoint(x: 0, y: midHeight))
        
        for x in stride(from: 0, through: width, by: 1) {
            let relativeX = x / wavelength
            let sine = sin((relativeX + offset) * .pi * 2)
            let y = midHeight + sine * 20
            path.addLine(to: CGPoint(x: x, y: y))
        }
        
        path.addLine(to: CGPoint(x: width, y: height))
        path.closeSubpath()
        
        return path
    }
}

// MARK: - Water Particles View

struct WaterParticlesView: View {
    @State private var particles: [WaterParticle] = (0..<20).map { _ in WaterParticle() }
    
    var body: some View {
        GeometryReader { geometry in
            ForEach(particles) { particle in
                Circle()
                    .fill(Color.cyan.opacity(particle.opacity))
                    .frame(width: particle.size, height: particle.size)
                    .position(particle.position(in: geometry.size))
                    .blur(radius: 1)
            }
        }
        .onAppear {
            // Animate particles
            Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
                for i in particles.indices {
                    particles[i].update()
                }
            }
        }
    }
}

struct WaterParticle: Identifiable {
    let id = UUID()
    var progress: CGFloat = CGFloat.random(in: 0...1)
    let xPosition: CGFloat = CGFloat.random(in: 0...1)
    let speed: CGFloat = CGFloat.random(in: 0.002...0.008)
    let size: CGFloat = CGFloat.random(in: 2...6)
    let opacity: Double = Double.random(in: 0.1...0.4)
    
    mutating func update() {
        progress += speed
        if progress > 1 {
            progress = 0
        }
    }
    
    func position(in size: CGSize) -> CGPoint {
        CGPoint(
            x: xPosition * size.width,
            y: progress * size.height
        )
    }
}

// MARK: - Audio Level Indicator

struct AudioLevelIndicator: View {
    let level: Float
    
    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 3) {
                ForEach(0..<20, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(barColor(for: index))
                        .frame(width: (geometry.size.width - 57) / 20)
                        .scaleY(barScale(for: index))
                }
            }
        }
    }
    
    private func barScale(for index: Int) -> CGFloat {
        let threshold = Float(index) / 20.0
        if level > threshold {
            return 0.3 + CGFloat(level - threshold) * 2
        }
        return 0.3
    }
    
    private func barColor(for index: Int) -> Color {
        let threshold = Float(index) / 20.0
        if level > threshold {
            if index < 12 {
                return .cyan
            } else if index < 16 {
                return .yellow
            } else {
                return .red
            }
        }
        return Color.white.opacity(0.2)
    }
}

extension View {
    func scaleY(_ scale: CGFloat) -> some View {
        self.scaleEffect(CGSize(width: 1, height: scale), anchor: .bottom)
    }
}

#Preview {
    AlarmTriggerView()
        .environmentObject(AlarmViewModel())
        .environmentObject(SoundDetectorViewModel())
}
