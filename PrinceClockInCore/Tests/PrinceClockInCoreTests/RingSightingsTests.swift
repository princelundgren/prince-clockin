import Foundation
import Testing
import PrinceClockInCore

private let id = UUID()
private let arc = TileRing.arc(fraction: 1)
private let t1 = at("2026-11-19T08:00:00Z")
private let t2 = at("2026-11-19T12:00:00Z")

private func sighting(_ ring: TileRing?, _ loginTime: Date?) -> [RingSighting] {
    [RingSighting(id: id, ring: ring, loginTime: loginTime)]
}

@Suite struct RingSightingsTests {
    @Test func nothingSweepsTheFirstTimeALoginIsShown() {
        var sightings = RingSightings()

        #expect(sightings.show(sighting(arc, t1)) == [])
    }

    @Test func aNewerLoginSweepsOnce() {
        var sightings = RingSightings()
        _ = sightings.show(sighting(arc, t1))

        #expect(sightings.show(sighting(arc, t2)) == [id])
        #expect(sightings.show(sighting(arc, t2)) == [])
    }

    @Test func theFirstLoginAfterBeingShownWithNoneSweeps() {
        var sightings = RingSightings()
        _ = sightings.show(sighting(.dashed, nil))

        #expect(sightings.show(sighting(arc, t1)) == [id])
    }

    @Test func anOlderLoginTimeDoesNotSweep() {
        var sightings = RingSightings()
        _ = sightings.show(sighting(arc, t2))

        #expect(sightings.show(sighting(arc, t1)) == [])
    }

    @Test func aPendingTileKeepsTheSweepForItsResult() {
        var sightings = RingSightings()
        _ = sightings.show(sighting(arc, t1))

        #expect(sightings.show(sighting(nil, t2)) == [])
        #expect(sightings.show(sighting(arc, t2)) == [id])
    }

    @Test func aLoginFirstShownPendingSweepsWhenANewerLoginFinishes() {
        var sightings = RingSightings()
        _ = sightings.show(sighting(nil, t1))

        #expect(sightings.show(sighting(arc, t2)) == [id])
    }

    @Test func aRingWithoutAnArcRecordsButDoesNotSweep() {
        var sightings = RingSightings()
        _ = sightings.show(sighting(arc, t1))

        #expect(sightings.show(sighting(.empty, t2)) == [])
        #expect(sightings.show(sighting(arc, t2)) == [])
    }
}
