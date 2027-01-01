import AppKit
import PrinceClockInCore
import SwiftUI

/// Launch at login, for Settings → General and the setup list: the system's current state, changed
/// at once, with what it needs or why it failed under it. The status is read again when the view
/// appears and when the app becomes active, since the user can change it in System Settings.
struct LaunchAtLoginToggle: View {
    @State private var status = LaunchAtLoginStatus.off
    @State private var failure: LaunchAtLoginFailure?

    var body: some View {
        let setting = launchAtLoginSetting(status: status, failure: failure)
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Launch at login", isOn: binding(isOn: setting.isOn))
            SettingsNote("PrinceClockIn opens automatically when you log in to your Mac.")
            switch setting.note {
            case .needsApproval(let note):
                HStack {
                    SettingsNote(note)
                    Spacer()
                    Button("Open…", action: LaunchAtLogin.openLoginItemsSettings)
                        .controlSize(.small)
                }
            case .failed(let note):
                SettingsNote(note)
            case nil:
                EmptyView()
            }
        }
        .onAppear { status = LaunchAtLogin.status }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            status = LaunchAtLogin.status
        }
    }

    /// Reads the system's answer back after each change, since registering can need the user's
    /// approval in System Settings.
    private func binding(isOn: Bool) -> Binding<Bool> {
        Binding(
            get: { isOn },
            set: { enabled in
                do {
                    try LaunchAtLogin.setEnabled(enabled)
                    failure = nil
                } catch {
                    failure = LaunchAtLoginFailure(turningOn: enabled, reason: error.localizedDescription)
                }
                status = LaunchAtLogin.status
            })
    }
}
