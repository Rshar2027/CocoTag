import SwiftUI
import SwiftData
import UserNotifications

@main
struct NFCAlarmApp: App {
    @State private var scheduler = AlarmScheduler()
    @State private var audio = AudioEngine()
    @State private var firingCoordinator = AlarmFiringCoordinator()
    @State private var notificationProxy = NotificationDelegateProxy()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(scheduler)
                .environment(audio)
                .environment(firingCoordinator)
                .onAppear {
                    notificationProxy.firingCoordinator = firingCoordinator
                    UNUserNotificationCenter.current().delegate = notificationProxy
                }
        }
        .modelContainer(for: [Alarm.self, NFCTag.self, DismissEvent.self])
    }
}

// MARK: - Root view

struct RootView: View {
    @AppStorage("onboarding.complete") private var onboardingComplete: Bool = false
    @Environment(AlarmFiringCoordinator.self) private var firingCoordinator
    @Environment(\.modelContext) private var modelContext
    @Query private var alarms: [Alarm]
    @State private var tab: BottomNavTab = .home
    @State private var showSettings = false
    @State private var simulateFire = false

    var body: some View {
        Group {
            if !onboardingComplete {
                OnboardingView()
            } else {
                routedContent
            }
        }
        .onAppear { firingCoordinator.modelContext = modelContext }
    }

    @ViewBuilder
    private var routedContent: some View {
        if let fire = firingCoordinator.activeFire {
            ActiveAlarmView(
                alarm: fire.alarm,
                firedAt: fire.firedAt,
                onDismissed: { firingCoordinator.dismiss() }
            )
            .ignoresSafeArea()
        } else if simulateFire, let mockAlarm = alarms.first {
            ActiveAlarmView(
                alarm: mockAlarm,
                firedAt: .now,
                onDismissed: { simulateFire = false }
            )
            .ignoresSafeArea()
        } else {
            mainTabs
        }
    }

    @ViewBuilder
    private var mainTabs: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .home: AlarmListView(simulateFire: $simulateFire)
                case .tags: TagManagerView()
                case .history: HistoryView()
                case .search: SettingsView()
                }
            }
            BottomNav(active: $tab)
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }
}
