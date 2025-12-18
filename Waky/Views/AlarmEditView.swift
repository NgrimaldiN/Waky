import SwiftUI

struct AlarmEditView: View {
    @Environment(\.dismiss) var dismiss
    
    let alarm: Alarm?
    let onSave: (Alarm) -> Void
    
    @State private var time = Date()
    @State private var label = "Wake Up"
    @State private var selectedSound = AlarmSound.radar
    @State private var repeatDays: Set<Weekday> = []
    @State private var isEnabled = true
    
    init(alarm: Alarm?, onSave: @escaping (Alarm) -> Void) {
        self.alarm = alarm
        self.onSave = onSave
        
        if let alarm = alarm {
            _time = State(initialValue: alarm.time)
            _label = State(initialValue: alarm.label)
            _selectedSound = State(initialValue: alarm.sound)
            _repeatDays = State(initialValue: alarm.repeatDays)
            _isEnabled = State(initialValue: alarm.isEnabled)
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(red: 0.05, green: 0.05, blue: 0.12)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Time Picker
                        timePickerSection
                        
                        // Label
                        labelSection
                        
                        // Repeat Days
                        repeatSection
                        
                        // Sound Selection
                        soundSection
                        
                        // Info card
                        infoCard
                    }
                    .padding()
                }
            }
            .navigationTitle(alarm == nil ? "New Alarm" : "Edit Alarm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.cyan)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveAlarm()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.cyan)
                }
            }
            .toolbarBackground(Color(red: 0.05, green: 0.05, blue: 0.12), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
    
    // MARK: - Sections
    
    private var timePickerSection: some View {
        VStack(spacing: 8) {
            DatePicker(
                "",
                selection: $time,
                displayedComponents: .hourAndMinute
            )
            .datePickerStyle(.wheel)
            .labelsHidden()
            .colorInvert()
            .colorMultiply(.white)
        }
        .padding()
        .background(cardBackground)
    }
    
    private var labelSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Label", icon: "tag")
            
            TextField("Alarm label", text: $label)
                .textFieldStyle(.plain)
                .padding()
                .background(Color.white.opacity(0.05))
                .cornerRadius(12)
                .foregroundColor(.white)
        }
        .padding()
        .background(cardBackground)
    }
    
    private var repeatSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Repeat", icon: "repeat")
            
            HStack(spacing: 8) {
                ForEach(Weekday.allCases, id: \.self) { day in
                    DayButton(
                        day: day,
                        isSelected: repeatDays.contains(day)
                    ) {
                        if repeatDays.contains(day) {
                            repeatDays.remove(day)
                        } else {
                            repeatDays.insert(day)
                        }
                    }
                }
            }
            
            // Quick select buttons
            HStack(spacing: 12) {
                QuickSelectButton(title: "Weekdays") {
                    repeatDays = [.monday, .tuesday, .wednesday, .thursday, .friday]
                }
                
                QuickSelectButton(title: "Weekends") {
                    repeatDays = [.saturday, .sunday]
                }
                
                QuickSelectButton(title: "Every day") {
                    repeatDays = Set(Weekday.allCases)
                }
                
                QuickSelectButton(title: "Once") {
                    repeatDays = []
                }
            }
        }
        .padding()
        .background(cardBackground)
    }
    
    private var soundSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Sound", icon: "speaker.wave.2")
            
            Menu {
                ForEach(AlarmSound.allCases, id: \.self) { sound in
                    Button {
                        selectedSound = sound
                    } label: {
                        HStack {
                            Text(sound.rawValue)
                            if sound == selectedSound {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text(selectedSound.rawValue)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.up.chevron.down")
                        .foregroundColor(.cyan)
                }
                .padding()
                .background(Color.white.opacity(0.05))
                .cornerRadius(12)
            }
        }
        .padding()
        .background(cardBackground)
    }
    
    private var infoCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "shower.fill")
                .font(.title)
                .foregroundColor(.cyan)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Shower to Dismiss")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                
                Text("This alarm can only be turned off by detecting your shower sound.")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.cyan.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.cyan.opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.white.opacity(0.05))
    }
    
    // MARK: - Actions
    
    private func saveAlarm() {
        let newAlarm = Alarm(
            id: alarm?.id ?? UUID(),
            time: time,
            isEnabled: isEnabled,
            label: label.isEmpty ? "Wake Up" : label,
            sound: selectedSound,
            repeatDays: repeatDays,
            snoozesRemaining: alarm?.snoozesRemaining ?? 3
        )
        
        onSave(newAlarm)
        dismiss()
    }
}

// MARK: - Helper Views

struct SectionHeader: View {
    let title: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(.cyan)
            
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.white.opacity(0.7))
        }
    }
}

struct DayButton: View {
    let day: Weekday
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(String(day.name.prefix(1)))
                .font(.caption)
                .fontWeight(.semibold)
                .frame(width: 36, height: 36)
                .foregroundColor(isSelected ? .black : .white.opacity(0.6))
                .background(
                    Circle()
                        .fill(isSelected ? Color.cyan : Color.white.opacity(0.1))
                )
        }
    }
}

struct QuickSelectButton: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.cyan)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.cyan.opacity(0.1))
                .cornerRadius(8)
        }
    }
}

#Preview {
    AlarmEditView(alarm: nil) { _ in }
}
