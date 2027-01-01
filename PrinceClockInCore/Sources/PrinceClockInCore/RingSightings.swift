import Foundation

/// One login's tile as the panel shows it, for `RingSightings`.
public struct RingSighting: Equatable, Sendable {
    let id: UUID
    let ring: TileRing?
    let loginTime: Date?

    /// `ring` is `nil` for a tile with something pending.
    public init(id: UUID, ring: TileRing?, loginTime: Date?) {
        self.id = id
        self.ring = ring
        self.loginTime = loginTime
    }
}

/// The login time the panel last showed on each login's ring, which decides the rings that refill.
/// Held in memory only, so nothing sweeps the first time a login is shown after launch.
public struct RingSightings: Sendable {
    /// A `nil` value is a login shown with no login time, unlike one never shown.
    private var loginTimes: [UUID: Date?] = [:]

    public init() {}

    /// Records what the panel shows now and returns the logins whose ring sweeps: those with an
    /// arc whose login is newer than the one last shown, or that were last shown with none. A
    /// tile with no ring keeps what was recorded, so its sweep still plays on its result.
    public mutating func show(_ sightings: [RingSighting]) -> Set<UUID> {
        var sweeping: Set<UUID> = []
        for sighting in sightings {
            if sighting.ring == nil, loginTimes.keys.contains(sighting.id) { continue }
            let last = loginTimes.updateValue(sighting.loginTime, forKey: sighting.id)
            guard case .arc = sighting.ring, let last, let loginTime = sighting.loginTime else { continue }
            if last.map({ loginTime > $0 }) ?? true { sweeping.insert(sighting.id) }
        }
        return sweeping
    }
}
