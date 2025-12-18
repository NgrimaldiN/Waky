import Foundation
import UserNotifications

/// Service for scheduling and managing alarm notifications
class AlarmSchedulerService: ObservableObject {
    static let shared = AlarmSchedulerService()
    
    private let notificationCenter = UNUserNotificationCenter.current()
    
    @Published var isAuthorized = false
    
    private init() {
        checkAuthorizationStatus()
    }
    
    /// Request notification permission
    func requestAuthorization() {
        notificationCenter.requestAuthorization(options: [.alert, .sound, .badge, .criticalAlert]) { [weak self] granted, error in
            DispatchQueue.main.async {
                self?.isAuthorized = granted
            }
            
            if let error = error {
                print("Notification authorization error: \(error)")
            }
        }
    }
    
    /// Check current authorization status
    func checkAuthorizationStatus() {
        notificationCenter.getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }
    
    /// Schedule an alarm notification
    func scheduleAlarm(_ alarm: Alarm) {
        guard alarm.isEnabled, let triggerDate = alarm.nextTriggerDate else { return }
        
        // Remove any existing notifications for this alarm
        cancelAlarm(alarm)
        
        // Create notification content
        let content = UNMutableNotificationContent()
        content.title = "⏰ Wake Up!"
        content.body = alarm.label
        content.sound = UNNotificationSound.defaultCritical
        content.interruptionLevel = .critical
        content.categoryIdentifier = "ALARM_CATEGORY"
        
        // Add alarm ID to userInfo for handling
        content.userInfo = ["alarmId": alarm.id.uuidString]
        
        // Create trigger
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        // Create request
        let request = UNNotificationRequest(
            identifier: alarm.id.uuidString,
            content: content,
            trigger: trigger
        )
        
        // Schedule
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to schedule alarm: \(error)")
            } else {
                print("Alarm scheduled for \(triggerDate)")
            }
        }
        
        // If repeating, schedule the next occurrence too
        if !alarm.repeatDays.isEmpty {
            scheduleRepeatingAlarm(alarm)
        }
    }
    
    /// Schedule multiple notifications for repeating alarm
    private func scheduleRepeatingAlarm(_ alarm: Alarm) {
        let calendar = Calendar.current
        let alarmComponents = calendar.dateComponents([.hour, .minute], from: alarm.time)
        
        for weekday in alarm.repeatDays {
            var dateComponents = DateComponents()
            dateComponents.hour = alarmComponents.hour
            dateComponents.minute = alarmComponents.minute
            dateComponents.weekday = weekday.rawValue
            
            let content = UNMutableNotificationContent()
            content.title = "⏰ Wake Up!"
            content.body = alarm.label
            content.sound = UNNotificationSound.defaultCritical
            content.interruptionLevel = .critical
            content.categoryIdentifier = "ALARM_CATEGORY"
            content.userInfo = ["alarmId": alarm.id.uuidString]
            
            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            
            let requestId = "\(alarm.id.uuidString)-\(weekday.rawValue)"
            let request = UNNotificationRequest(
                identifier: requestId,
                content: content,
                trigger: trigger
            )
            
            notificationCenter.add(request) { error in
                if let error = error {
                    print("Failed to schedule repeating alarm: \(error)")
                }
            }
        }
    }
    
    /// Cancel a scheduled alarm
    func cancelAlarm(_ alarm: Alarm) {
        // Remove one-time notification
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [alarm.id.uuidString])
        
        // Remove repeating notifications
        let repeatIds = Weekday.allCases.map { "\(alarm.id.uuidString)-\($0.rawValue)" }
        notificationCenter.removePendingNotificationRequests(withIdentifiers: repeatIds)
    }
    
    /// Cancel all scheduled alarms
    func cancelAllAlarms() {
        notificationCenter.removeAllPendingNotificationRequests()
    }
    
    /// Get all pending alarm notifications
    func getPendingAlarms() async -> [UNNotificationRequest] {
        await withCheckedContinuation { continuation in
            notificationCenter.getPendingNotificationRequests { requests in
                let alarmRequests = requests.filter { $0.content.categoryIdentifier == "ALARM_CATEGORY" }
                continuation.resume(returning: alarmRequests)
            }
        }
    }
    
    /// Set up notification categories and actions
    func setupNotificationCategories() {
        let snoozeAction = UNNotificationAction(
            identifier: "SNOOZE_ACTION",
            title: "Snooze 5 min",
            options: []
        )
        
        let alarmCategory = UNNotificationCategory(
            identifier: "ALARM_CATEGORY",
            actions: [snoozeAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        
        notificationCenter.setNotificationCategories([alarmCategory])
    }
}
