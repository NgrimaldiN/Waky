import SwiftUI

struct ContentView: View {
    @EnvironmentObject var alarmViewModel: AlarmViewModel
    @EnvironmentObject var soundDetector: SoundDetectorViewModel
    @State private var showingAlarmTrigger = false
    
    var body: some View {
        ZStack {
            HomeView()
            
            // Full-screen alarm trigger overlay
            if alarmViewModel.isAlarmTriggered {
                AlarmTriggerView()
                    .transition(.opacity)
                    .zIndex(100)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: alarmViewModel.isAlarmTriggered)
    }
}

#Preview {
    ContentView()
        .environmentObject(AlarmViewModel())
        .environmentObject(SoundDetectorViewModel())
}
