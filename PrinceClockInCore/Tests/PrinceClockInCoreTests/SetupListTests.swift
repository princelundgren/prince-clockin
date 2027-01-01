import Foundation
import Testing
import PrinceClockInCore

private let found: DiscoveredLogins = (["dev"], [DatabricksProfile(name: "dev", accountLevel: false)], [], [])
private let british = Locale(identifier: "en_GB")

@Suite struct SetupListTests {
    @Test func awsDefaultsToEightHoursAndTheRestToNoTimer() {
        let list = SetupList(found: found)!

        #expect(list.rows.map(\.sessionLength) == [.length(8 * 3600), .noTimer])
        #expect(list.rows.map(\.isTicked) == [true, true])
        #expect(Set(list.rows.map(\.id)).count == 2)
    }

    @Test func nothingFoundIsNoList() {
        #expect(SetupList(found: ([], [], [], [])) == nil)
    }

    @Test func aSectionPerCloudWithARowInTheAddMenusOrder() {
        let tenant = AzureTenant(
            account: AzureAccount(user: "dev@example.com", tenant: "00000000-0000-0000-0000-000000000001"),
            displayName: "analytics-dev")
        let list = SetupList(found: (
            [],
            [DatabricksProfile(name: "prod", accountLevel: true), DatabricksProfile(name: "dev", accountLevel: false)],
            [], [tenant]))!

        #expect(list.sections.map(\.title) == ["Databricks", "Azure"])
        #expect(list.sections.map { list.rows[$0.rows].map(\.name) } == [["dev", "prod"], ["analytics-dev"]])
    }

    @Test func theFourCloudsAreNamed() {
        let tenant = AzureTenant(account: AzureAccount(user: "dev@example.com", tenant: "t"), displayName: "prod")
        let list = SetupList(
            found: (["dev"], [DatabricksProfile(name: "dev", accountLevel: false)], ["dev@example.com"], [tenant]))!

        #expect(list.sections.map(\.title) == ["AWS", "Databricks", "Google Cloud", "Azure"])
    }

    @Test func theButtonCountsTickedRows() {
        var list = SetupList(found: found)!
        #expect(list.buttonTitle == "Track 2 Logins")
        list.rows[0].isTicked = false
        #expect(list.buttonTitle == "Track 1 Login")
        list.rows[1].isTicked = false
        #expect(list.buttonTitle == "Track Logins")
        #expect(list.logins(locale: british) == nil)
    }

    @Test func theTickedLoginsComeWithTheirLengthsInTheListsOrder() {
        var list = SetupList(found: found)!
        list.rows[1].sessionLength = .length(12 * 3600)

        let logins = list.logins(locale: british)

        #expect(logins?.map(\.kind) == [
            .awsSSOSession(name: "dev"), .databricksProfile(name: "dev", accountLevel: false),
        ])
        #expect(logins?.map(\.sessionLength) == [8 * 3600, 12 * 3600])
    }

    @Test func onlyATickedRowsRefusedHoursStopTracking() {
        var list = SetupList(found: found)!
        list.rows[1].sessionLength = .custom
        #expect(list.rows[1].refusal(locale: british) == .notANumberOfHours)
        #expect(list.logins(locale: british) == nil)
        list.rows[1].isTicked = false
        #expect(list.logins(locale: british)?.map(\.displayName) == ["dev"])
    }

    @Test func customHoursReadInTheLocalesFormat() {
        var list = SetupList(found: found)!
        list.rows[1].sessionLength = .custom
        list.rows[1].customHours = "1,5"

        #expect(list.logins(locale: Locale(identifier: "sv_SE"))?.last?.sessionLength == 5400)
    }
}
