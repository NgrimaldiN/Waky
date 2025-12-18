import SwiftUI
import Combine

/// ViewModel for managing the list of alarms
@MainActor
class AlarmViewModel: ObservableObject {
    @Published var alarms: [Alarm] = []
    @Published var isAlarmTriggered = false
    @Published var triggeredAlarm: Alarm?
    @Published var snoozesRemaining = 3
    
    private let storageKey = "saved_alarms"
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadAlarms()
        setupNotificationObserver()
    }
    
    /// Load alarms from UserDefaults
    func loadAlarms() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([Alarm].self, from: data) {
            alarms = decoded
        }
    }
    
    /// Save alarms to UserDefaults
    func saveAlarms() {
        if let encoded = try? JSONEncoder().encode(alarms) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
    
    /// Add a new alarm
    func addAlarm(_ alarm: Alarm) {
        alarms.append(alarm)
        saveAlarms()
        
        if alarm.isEnabled {
            AlarmSchedulerService.shared.scheduleAlarm(alarm)
        }
    }
    
    /// Update an existing alarm
    func updateAlarm(_ alarm: Alarm) {
        if let index = alarms.firstIndex(where: { $0.id == alarm.id }) {
            alarms[index] = alarm
            saveAlarms()
            
            // Reschedule notification
            AlarmSchedulerService.shared.cancelAlarm(alarm)
            if alarm.isEnabled {
                AlarmSchedulerService.shared.scheduleAlarm(alarm)
            }
        }
    }
    
    /// Delete an alarm
    func deleteAlarm(_ alarm: Alarm) {
        AlarmSchedulerService.shared.cancelAlarm(alarm)
        alarms.removeAll { $0.id == alarm.id }
        saveAlarms()
    }
    
    /// Toggle alarm enabled state
    func toggleAlarm(_ alarm: Alarm) {
        var updatedAlarm = alarm
        updatedAlarm.isEnabled.toggle()
        updateAlarm(updatedAlarm)
    }
    
    /// Trigger an alarm (called when notification fires or for testing)
    func triggerAlarm(_ alarm: Alarm) {
        triggeredAlarm = alarm
        snoozesRemaining = alarm.snoozesRemaining
        isAlarmTriggered = true
        
        // Start playing alarm sound
        AlarmPlayerService.shared.startAlarm(sound: alarm.sound)
    }
    
    /// Dismiss the current alarm (called when shower is detected)
    func dismissAlarm() {
        AlarmPlayerService.shared.stopAlarm()
        
        if var alarm = triggeredAlarm {
            // If one-time alarm, disable it
            if alarm.repeatDays.isEmpty {
                alarm.isEnabled = false
                updateAlarm(alarm)
            }
        }
        
        isAlarmTriggered = false
        triggeredAlarm = nil
        snoozesRemaining = 3
    }
    
    /// Snooze the current alarm
    func snoozeAlarm() {
        guard snoozesRemaining > 0 else { return }
        
        snoozesRemaining -= 1
        AlarmPlayerService.shared.snooze(duration: 300) // 5 minutes
        
        // Temporarily hide the trigger view
        isAlarmTriggered = false
        
        // Show again after snooze
        DispatchQueue.main.asyncAfter(deadline: .now() + 300) { [weak self] in
            if let alarm = self?.triggeredAlarm {
                self?.isAlarmTriggered = true
            }
        }
    }
    
    /// Get the next upcoming alarm
    var nextAlarm: Alarm? {
        alarms
            .filter { $0.isEnabled && $0.nextTriggerDate != nil }
            .sorted { ($0.nextTriggerDate ?? .distantFuture) < ($1.nextTriggerDate ?? .distantFuture) }
            .first
    }
    
    /// Set up observer for notification triggers
    private func setupNotificationObserver() {
        NotificationCenter.default.publisher(for: NSNotification.Name("AlarmTriggered"))
            .compactMap { $0.userInfo?["alarmId"] as? String }
            .compactMap { UUID(uuidString: $0) }
            .sink { [weak self] alarmId in
                if let alarm = self?.alarms.first(where: { $0.id == alarmId }) {
                    self?.triggerAlarm(alarm)
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Demo/Testing
    
    /// Trigger demo alarm for testing (1 second from now)
    func triggerDemoAlarm() {
        var demoAlarm = Alarm(
            time: Date().addingTimeInterval(1),
            label: "Demo Alarm",
            sound: .radar
        )
        
        triggerAlarm(demoAlarm)
    }
}
