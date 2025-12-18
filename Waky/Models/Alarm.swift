import Foundation

/// Represents an alarm with its configuration
struct Alarm: Identifiable, Codable, Equatable {
    let id: UUID
    var time: Date
    var isEnabled: Bool
    var label: String
    var sound: AlarmSound
    var repeatDays: Set<Weekday>
    var snoozesRemaining: Int
    
    init(
        id: UUID = UUID(),
        time: Date = Date(),
        isEnabled: Bool = true,
        label: String = "Wake Up",
        sound: AlarmSound = .radar,
        repeatDays: Set<Weekday> = [],
        snoozesRemaining: Int = 3
    ) {
        self.id = id
        self.time = time
        self.isEnabled = isEnabled
        self.label = label
        self.sound = sound
        self.repeatDays = repeatDays
        self.snoozesRemaining = snoozesRemaining
    }
    
    /// Returns the next trigger date for this alarm
    var nextTriggerDate: Date? {
        guard isEnabled else { return nil }
        
        let calendar = Calendar.current
        let now = Date()
        
        // Get hour and minute components from alarm time
        let alarmComponents = calendar.dateComponents([.hour, .minute], from: time)
        
        if repeatDays.isEmpty {
            // One-time alarm: set for today or tomorrow
            var targetDate = calendar.date(
                bySettingHour: alarmComponents.hour ?? 0,
                minute: alarmComponents.minute ?? 0,
                second: 0,
                of: now
            ) ?? now
            
            if targetDate <= now {
                targetDate = calendar.date(byAdding: .day, value: 1, to: targetDate) ?? targetDate
            }
            return targetDate
        } else {
            // Repeating alarm: find next matching weekday
            var daysToAdd = 0
            let currentWeekday = calendar.component(.weekday, from: now)
            
            for i in 0..<7 {
                let checkWeekday = ((currentWeekday - 1 + i) % 7) + 1
                if let weekday = Weekday(rawValue: checkWeekday), repeatDays.contains(weekday) {
                    var targetDate = calendar.date(byAdding: .day, value: i, to: now) ?? now
                    targetDate = calendar.date(
                        bySettingHour: alarmComponents.hour ?? 0,
                        minute: alarmComponents.minute ?? 0,
                        second: 0,
                        of: targetDate
                    ) ?? targetDate
                    
                    if targetDate > now {
                        return targetDate
                    }
                }
            }
            
            // If we get here, find the first matching day next week
            for i in 0..<7 {
                let checkWeekday = ((currentWeekday - 1 + i) % 7) + 1
                if let weekday = Weekday(rawValue: checkWeekday), repeatDays.contains(weekday) {
                    var targetDate = calendar.date(byAdding: .day, value: i + 7, to: now) ?? now
                    targetDate = calendar.date(
                        bySettingHour: alarmComponents.hour ?? 0,
                        minute: alarmComponents.minute ?? 0,
                        second: 0,
                        of: targetDate
                    ) ?? targetDate
                    return targetDate
                }
            }
        }
        
        return nil
    }
    
    /// Formatted time string
    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: time)
    }
    
    /// Repeat days description
    var repeatDescription: String {
        if repeatDays.isEmpty {
            return "One time"
        } else if repeatDays.count == 7 {
            return "Every day"
        } else if repeatDays == [.saturday, .sunday] {
            return "Weekends"
        } else if repeatDays == [.monday, .tuesday, .wednesday, .thursday, .friday] {
            return "Weekdays"
        } else {
            return repeatDays.sorted { $0.rawValue < $1.rawValue }
                .map { $0.shortName }
                .joined(separator: ", ")
        }
    }
}

/// Days of the week
enum Weekday: Int, Codable, CaseIterable, Hashable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7
    
    var name: String {
        switch self {
        case .sunday: return "Sunday"
        case .monday: return "Monday"
        case .tuesday: return "Tuesday"
        case .wednesday: return "Wednesday"
        case .thursday: return "Thursday"
        case .friday: return "Friday"
        case .saturday: return "Saturday"
        }
    }
    
    var shortName: String {
        String(name.prefix(3))
    }
}

/// Available alarm sounds
enum AlarmSound: String, Codable, CaseIterable {
    case radar = "Radar"
    case beacon = "Beacon"
    case chimes = "Chimes"
    case circuit = "Circuit"
    case constellation = "Constellation"
    case cosmic = "Cosmic"
    case crystals = "Crystals"
    case hillside = "Hillside"
    case illuminate = "Illuminate"
    case nightOwl = "Night Owl"
    case opening = "Opening"
    case playtime = "Playtime"
    case presto = "Presto"
    case radar2 = "Radar 2"
    case radiate = "Radiate"
    case ripples = "Ripples"
    case sencha = "Sencha"
    case signal = "Signal"
    case silk = "Silk"
    case slowRise = "Slow Rise"
    case stargaze = "Stargaze"
    case summit = "Summit"
    case twinkle = "Twinkle"
    case uplift = "Uplift"
    case waves = "Waves"
    
    /// System sound file name (using built-in iOS sounds as fallback)
    var systemSoundName: String {
        return rawValue.lowercased().replacingOccurrences(of: " ", with: "_")
    }
}
