import SwiftUI

struct HomeView: View {
    @EnvironmentObject var viewModel: AlarmViewModel
    @State private var showingAddAlarm = false
    @State private var selectedAlarm: Alarm?
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Gradient background
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.05, blue: 0.15),
                        Color(red: 0.1, green: 0.1, blue: 0.25)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Header
                    headerView
                    
                    // Next alarm card
                    if let nextAlarm = viewModel.nextAlarm {
                        NextAlarmCard(alarm: nextAlarm)
                    }
                    
                    // Alarm list
                    alarmListView
                    
                    Spacer()
                    
                    // Demo button for testing
                    #if DEBUG
                    Button {
                        viewModel.triggerDemoAlarm()
                    } label: {
                        Label("Test Alarm", systemImage: "bell.fill")
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .padding(.bottom, 8)
                    #endif
                }
                .padding(.horizontal)
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingAddAlarm) {
                AlarmEditView(alarm: nil) { newAlarm in
                    viewModel.addAlarm(newAlarm)
                }
            }
            .sheet(item: $selectedAlarm) { alarm in
                AlarmEditView(alarm: alarm) { updatedAlarm in
                    viewModel.updateAlarm(updatedAlarm)
                }
            }
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.title2)
                    .fontWeight(.medium)
                    .foregroundColor(.white.opacity(0.7))
                
                Text("Waky")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.cyan, .blue, .purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
            
            Spacer()
            
            Button {
                showingAddAlarm = true
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.cyan, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .cyan.opacity(0.5), radius: 10)
            }
        }
        .padding(.top, 60)
    }
    
    private var alarmListView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(viewModel.alarms) { alarm in
                    AlarmRow(alarm: alarm) {
                        viewModel.toggleAlarm(alarm)
                    }
                    .onTapGesture {
                        selectedAlarm = alarm
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.deleteAlarm(alarm)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<21: return "Good evening"
        default: return "Good night"
        }
    }
}

// MARK: - Next Alarm Card

struct NextAlarmCard: View {
    let alarm: Alarm
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "shower.fill")
                    .font(.title2)
                    .foregroundColor(.cyan)
                
                Text("Next Alarm")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                
                Spacer()
                
                if let date = alarm.nextTriggerDate {
                    Text(timeUntil(date))
                        .font(.caption)
                        .foregroundColor(.cyan)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.cyan.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
            
            HStack(alignment: .bottom) {
                Text(alarm.formattedTime)
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text(alarm.label)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                    
                    Text(alarm.repeatDescription)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.1),
                            Color.white.opacity(0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }
    
    private func timeUntil(_ date: Date) -> String {
        let interval = date.timeIntervalSinceNow
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        
        if hours > 0 {
            return "in \(hours)h \(minutes)m"
        } else {
            return "in \(minutes)m"
        }
    }
}

// MARK: - Alarm Row

struct AlarmRow: View {
    let alarm: Alarm
    let onToggle: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(alarm.formattedTime)
                    .font(.system(size: 32, weight: .semibold, design: .rounded))
                    .foregroundColor(alarm.isEnabled ? .white : .white.opacity(0.4))
                
                HStack(spacing: 8) {
                    Text(alarm.label)
                        .font(.subheadline)
                    
                    Text("•")
                    
                    Text(alarm.repeatDescription)
                        .font(.caption)
                }
                .foregroundColor(.white.opacity(0.5))
            }
            
            Spacer()
            
            Toggle("", isOn: Binding(
                get: { alarm.isEnabled },
                set: { _ in onToggle() }
            ))
            .toggleStyle(SwitchToggleStyle(tint: .cyan))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(alarm.isEnabled ? 0.08 : 0.03))
        )
    }
}

#Preview {
    HomeView()
        .environmentObject(AlarmViewModel())
        .environmentObject(SoundDetectorViewModel())
}
