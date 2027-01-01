import Foundation

/// One found login in the setup list.
public struct SetupRow: Equatable, Identifiable, Sendable {
    public let candidate: AddLoginCandidate
    /// Whether Track tracks it.
    public var isTicked = true
    public var sessionLength: SessionLengthChoice
    /// Custom…'s number of hours, as typed.
    public var customHours = ""

    init(candidate: AddLoginCandidate) {
        self.candidate = candidate
        sessionLength = sessionLengthChoice(for: Login.defaultSessionLength(for: candidate.loginKind))
    }

    /// Unique in a list, which names alone aren't.
    public var id: LoginKind { candidate.loginKind }

    public var name: String { candidate.name }

    /// Why Custom…'s hours can't be used; `nil` with another choice or usable hours.
    public func refusal(locale: Locale) -> SessionLengthRefusal? {
        do throws(SessionLengthRefusal) {
            _ = try chosenSessionLength(sessionLength, customHours: customHours, locale: locale)
            return nil
        } catch {
            return error
        }
    }

    /// The login to track, or `nil` while its hours are refused.
    fileprivate func login(locale: Locale) -> Login? {
        do throws(SessionLengthRefusal) {
            let length = try chosenSessionLength(sessionLength, customHours: customHours, locale: locale)
            return Login(displayName: name, kind: candidate.loginKind, sessionLength: length)
        } catch {
            return nil
        }
    }
}

/// One cloud's part of the setup list.
public struct SetupSection: Equatable, Identifiable, Sendable {
    public let title: String
    /// Its rows' indices in `SetupList.rows`.
    public let rows: Range<Int>

    public var id: String { title }
}

/// What the panel offers while no login is tracked and discovery found some: every found login,
/// ticked and with a session length, to track in one step.
public struct SetupList: Equatable, Sendable {
    public static let title = "Set Up Your Logins"
    public static let prompt = "Choose how long each sign-in lasts."
    public static let noTimerNote = "With No timer, a login has no countdown and no notification."

    /// In the + menu's order. Change a row's tick, length and hours, not which rows there are, since
    /// `sections` index into them.
    public var rows: [SetupRow]

    /// `nil` when nothing was found.
    public init?(found: DiscoveredLogins) {
        rows = addLoginCandidates(in: found).map(SetupRow.init)
        guard !rows.isEmpty else { return nil }
    }

    /// A section for each cloud with a row.
    public var sections: [SetupSection] {
        var sections: [SetupSection] = []
        for (index, row) in rows.enumerated() {
            let title = cloudName(row.candidate)
            if let last = sections.last, last.title == title {
                sections[sections.count - 1] = SetupSection(title: title, rows: last.rows.lowerBound..<index + 1)
            } else {
                sections.append(SetupSection(title: title, rows: index..<index + 1))
            }
        }
        return sections
    }

    /// "Track 2 Logins", counting the ticked rows.
    public var buttonTitle: String {
        switch rows.count(where: \.isTicked) {
        case 0: "Track Logins"
        case 1: "Track 1 Login"
        case let count: "Track \(count) Logins"
        }
    }

    /// The ticked rows' logins, in the list's order; `nil` with none ticked or a ticked row's hours
    /// refused.
    public func logins(locale: Locale) -> [Login]? {
        let ticked = rows.filter(\.isTicked)
        let logins = ticked.compactMap { $0.login(locale: locale) }
        return ticked.isEmpty || logins.count < ticked.count ? nil : logins
    }
}

private func cloudName(_ candidate: AddLoginCandidate) -> String {
    switch candidate {
    case .awsSSOSession: "AWS"
    case .databricksProfile: "Databricks"
    case .gcloudAccount: "Google Cloud"
    case .azureTenant: "Azure"
    }
}
