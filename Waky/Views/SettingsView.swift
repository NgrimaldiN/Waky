import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var alarmViewModel: AlarmViewModel
    @EnvironmentObject var soundDetector: SoundDetectorViewModel
    
    @State private var showingPermissionAlert = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.05, green: 0.05, blue: 0.12)
                    .ignoresSafeArea()
                
                List {
                    // Permissions Section
                    Section {
                        permissionRow(
                            title: "Microphone",
                            icon: "mic.fill",
                            isGranted: soundDetector.hasPermission,
                            description: "Required to detect shower sounds"
                        )
                        
                        permissionRow(
                            title: "Notifications",
                            icon: "bell.fill",
                            isGranted: AlarmSchedulerService.shared.isAuthorized,
                            description: "Required for alarm notifications"
                        )
                    } header: {
                        Text("Permissions")
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                    
                    // Sound Detection Section
                    Section {
                        HStack {
                            Label("Detection Sensitivity", systemImage: "waveform")
                            Spacer()
                            Text("Standard")
                                .foregroundColor(.gray)
                        }
                        
                        NavigationLink {
                            TestSoundDetectionView()
                        } label: {
                            Label("Test Sound Detection", systemImage: "speaker.wave.3")
                        }
                    } header: {
                        Text("Sound Detection")
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                    
                    // Alarm Settings Section
                    Section {
                        HStack {
                            Label("Default Snoozes", systemImage: "moon.zzz")
                            Spacer()
                            Text("3")
                                .foregroundColor(.gray)
                        }
                        
                        HStack {
                            Label("Snooze Duration", systemImage: "clock")
                            Spacer()
                            Text("5 minutes")
                                .foregroundColor(.gray)
                        }
                    } header: {
                        Text("Alarm Settings")
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                    
                    // About Section
                    Section {
                        HStack {
                            Label("Version", systemImage: "info.circle")
                            Spacer()
                            Text("1.0.0")
                                .foregroundColor(.gray)
                        }
                        
                        Link(destination: URL(string: "https://github.com")!) {
                            Label("GitHub", systemImage: "link")
                        }
                    } header: {
                        Text("About")
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                    
                    #if DEBUG
                    // Debug Section
                    Section {
                        Button {
                            alarmViewModel.triggerDemoAlarm()
                            dismiss()
                        } label: {
                            Label("Trigger Test Alarm", systemImage: "bell.badge")
                                .foregroundColor(.orange)
                        }
                    } header: {
                        Text("Debug")
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                    #endif
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.cyan)
                }
            }
            .toolbarBackground(Color(red: 0.05, green: 0.05, blue: 0.12), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
    
    private func permissionRow(title: String, icon: String, isGranted: Bool, description: String) -> some View {
        HStack {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            } icon: {
                Image(systemName: icon)
                    .foregroundColor(.cyan)
            }
            
            Spacer()
            
            Image(systemName: isGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(isGranted ? .green : .red)
        }
    }
}

// MARK: - Test Sound Detection View

struct TestSoundDetectionView: View {
    @EnvironmentObject var soundDetector: SoundDetectorViewModel
    @State private var isTestRunning = false
    
    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.12)
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.cyan.opacity(0.2))
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "shower.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.cyan)
                }
                
                // Instructions
                VStack(spacing: 12) {
                    Text("Test Shower Detection")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Turn on your shower and tap Start to test if the app can detect it.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                // Audio level meter
                if isTestRunning {
                    VStack(spacing: 16) {
                        AudioLevelIndicator(level: soundDetector.audioLevel)
                            .frame(height: 50)
                            .padding(.horizontal)
                        
                        Text("Detected: \(soundDetector.lastDetectedSound.isEmpty ? "Listening..." : soundDetector.lastDetectedSound)")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Text("Confidence: \(soundDetector.confidencePercentage)")
                            .font(.subheadline)
                            .foregroundColor(.cyan)
                        
                        // Progress
                        ProgressView(value: soundDetector.detectionProgress)
                            .tint(.cyan)
                            .padding(.horizontal, 40)
                        
                        if soundDetector.detectionState.isConfirmed {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text("Shower Detected!")
                                    .foregroundColor(.green)
                            }
                            .font(.headline)
                        }
                    }
                }
                
                Spacer()
                
                // Start/Stop button
                Button {
                    if isTestRunning {
                        soundDetector.stopListening()
                        isTestRunning = false
                    } else {
                        Task {
                            await soundDetector.requestPermission()
                            soundDetector.startListening()
                            isTestRunning = true
                        }
                    }
                } label: {
                    Text(isTestRunning ? "Stop Test" : "Start Test")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(isTestRunning ? Color.red : Color.cyan)
                        )
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .padding(.top, 40)
        }
        .navigationTitle("Test Detection")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            if isTestRunning {
                soundDetector.stopListening()
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AlarmViewModel())
        .environmentObject(SoundDetectorViewModel())
}
