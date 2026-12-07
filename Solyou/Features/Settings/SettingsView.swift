import SolyouCore
import SwiftData
import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    var settings: AppSettings?
    var habits: [Habit]
    var onChanged: () -> Void

    @Environment(\.openURL) private var openURL
    @State private var authorization: UNAuthorizationStatus = .notDetermined

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            StarfieldView(animated: false)
            List {
                Section {
                    Toggle("Evening nudge", isOn: nudgeEnabled)
                    if settings?.eveningNudgeEnabled == true {
                        DatePicker("Time", selection: nudgeDate, displayedComponents: .hourAndMinute)
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("If a build habit is still open, \(Brand.displayName) reminds you once in the evening. The message stays general, because it repeats even when you have not opened the app.")
                }
                .listRowBackground(Color.white.opacity(0.05))

                Section {
                    Text(authorizationLabel)
                        .foregroundStyle(Palette.ink.color)
                    if authorization == .denied {
                        Button("Open iOS Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                openURL(url)
                            }
                        }
                    } else if authorization != .authorized {
                        Button("Allow reminders") {
                            Task {
                                _ = await ReminderScheduler.requestAuthorization()
                                await reloadAuthorization()
                                onChanged()
                            }
                        }
                    }
                }
                .listRowBackground(Color.white.opacity(0.05))

                Section {
                    NavigationLink("Support services") {
                        SupportResourcesView()
                    }
                } footer: {
                    Text(SupportDirectory.disclaimer)
                }
                .listRowBackground(Color.white.opacity(0.05))

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(Brand.displayName)
                            .font(.headline)
                            .foregroundStyle(Palette.ink.color)
                        Text(Brand.tagline)
                            .foregroundStyle(Palette.muted.color)
                        Text("\(Brand.company) · \(Brand.maker)")
                            .foregroundStyle(Palette.ink.color)
                        Text(Brand.region)
                            .foregroundStyle(Palette.muted.color)
                        Text("Habits stay on this device. There is no account, no server, and no analytics.")
                            .font(.footnote)
                            .foregroundStyle(Palette.muted.color)
                            .padding(.top, 4)
                        Text(versionLine)
                            .font(.caption)
                            .foregroundStyle(Palette.muted.color)
                            .padding(.top, 6)
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Color.white.opacity(0.05))
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .tint(Palette.gold.color)
        .task { await reloadAuthorization() }
    }

    private var nudgeEnabled: Binding<Bool> {
        Binding(
            get: { settings?.eveningNudgeEnabled ?? true },
            set: { newValue in
                settings?.eveningNudgeEnabled = newValue
                onChanged()
            }
        )
    }

    private var nudgeDate: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    from: DateComponents(
                        hour: settings?.eveningNudgeHour ?? 20,
                        minute: settings?.eveningNudgeMinute ?? 30
                    )
                ) ?? .now
            },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                settings?.eveningNudgeHour = parts.hour ?? 20
                settings?.eveningNudgeMinute = parts.minute ?? 30
                onChanged()
            }
        )
    }

    private var authorizationLabel: String {
        switch authorization {
        case .authorized, .provisional, .ephemeral:
            return "Reminders are allowed."
        case .denied:
            return "Reminders are off in iOS Settings."
        case .notDetermined:
            return "Reminders have not been requested yet."
        @unknown default:
            return "Reminder permission is unknown."
        }
    }

    private var versionLine: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "Version \(version) (\(build))"
    }

    private func reloadAuthorization() async {
        authorization = await ReminderScheduler.status()
    }
}
