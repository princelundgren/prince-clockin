import Foundation

/// Which drawing of the timer key the menu bar item shows.
public enum MenuBarGlyph: CaseIterable, Sendable {
    /// The timer key alone: nothing needs the user, or a login is running.
    case plain
    /// With an ✕ badge: something failed or a login expired.
    case failed
    /// With an ! badge: a login expires soon.
    case expiring
}

/// What the menu bar item shows for one state: a glyph, whether it pulses, and the one label
/// VoiceOver reads. The item shows no text.
public struct MenuBarLabel: Equatable, Sendable {
    /// The glyph, drawn as a template image.
    public let glyph: MenuBarGlyph
    /// Whether the glyph pulses, which only logging in does.
    public let isPulsing: Bool
    /// Whether the dot that says an update is waiting follows the glyph.
    public let showsUpdateDot: Bool
    /// The whole item's label for VoiceOver, with durations in the wide style.
    public let accessibilityLabel: String
}

/// The menu bar label for `status`, naming the login it is about from `logins`. `updateVersion` is
/// the waiting update's version, or `nil` when none waits.
public func menuBarLabel(
    for status: MenuBarStatus, logins: [Login], updateVersion: String?, locale: Locale
) -> MenuBarLabel {
    func name(_ id: UUID) -> String {
        logins.first { $0.id == id }?.displayName ?? "a login"
    }
    let glyph: MenuBarGlyph
    var isPulsing = false
    let spoken: String
    switch status {
    case .loggingIn(let progress):
        glyph = .plain
        isPulsing = true
        spoken = "logging in, \(batchProgressText(progress))"
    case .failure:
        glyph = .failed
        spoken = "something failed"
    case .expired(let id):
        glyph = .failed
        spoken = "\(name(id)) expired"
    case .expiring(let id, let remaining):
        glyph = .expiring
        spoken = "\(name(id)) expiring in \(spokenTimeLeftText(remaining, locale: locale))"
    case .ok(let id, let remaining):
        glyph = .plain
        spoken = "\(name(id)) expires in \(spokenTimeLeftText(remaining, locale: locale))"
    case .loggedIn(let id):
        glyph = .plain
        spoken = "\(name(id)) logged in"
    case .noTimer:
        glyph = .plain
        spoken = "no timer"
    }
    var accessibilityLabel = "PrinceClockIn, \(spoken)"
    if let updateVersion { accessibilityLabel += ", update \(updateVersion) available" }
    return MenuBarLabel(
        glyph: glyph, isPulsing: isPulsing, showsUpdateDot: updateVersion != nil,
        accessibilityLabel: accessibilityLabel)
}
