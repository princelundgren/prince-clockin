import PrinceClockInCore
import SwiftUI

/// The menu bar panel: banners, the running batch, one tile per login, the log-in actions and the
/// footer; with no login tracked, the setup list or the empty state in place of the tiles.
struct PanelView: View {
    private static let tileSpacing: CGFloat = 6

    let appModel: AppModel
    let updater: Updater
    let session: PanelSession
    let openSettings: () -> Void
    /// Add Logins…: Settings on Logins, with its + menu open.
    let addLogins: () -> Void
    /// Add a custom login…: Settings on Logins, on New custom login.
    let addCustomLogin: () -> Void
    @FocusState private var focus: PanelFocus?
    /// Each tile's height as last drawn, which sets how tall its list is.
    @State private var loginTileHeights: [UUID: CGFloat] = [:]
    @State private var presetTileHeights: [UUID: CGFloat] = [:]
    /// The setup list's rows' full height as last drawn.
    @State private var setupRowsHeight: CGFloat = 0
    /// The panel's height outside its two lists, as last drawn.
    @State private var heightOutsideLists: CGFloat = 0

    private var coordinator: Coordinator { appModel.coordinator }
    private var logins: [Login] { coordinator.model.state.logins }
    /// Each login's tile, in the order the panel took when it opened.
    private var tilePresentations: [(login: Login, tile: TilePresentation)] {
        coordinator.model.logins(inOrder: session.order).compactMap { login in
            coordinator.tile(for: login.id, locale: .current, calendar: .current).map { (login, $0) }
        }
    }
    private var dueCount: Int { coordinator.model.dueLogins(now: coordinator.now).count }
    private var showsLogInToDue: Bool {
        PrinceClockInCore.showsLogInToDue(dueCount: dueCount, isBatchRunning: coordinator.batch != nil)
    }
    /// The custom login whose Done the batch card shows.
    private var waitingForDone: UUID? {
        if case .waitingForDone(let id, _, _) = coordinator.batchCard { id } else { nil }
    }

    /// The setup list, while no login is tracked and discovery found some.
    private var setup: SetupList? { logins.isEmpty ? session.setup : nil }

    var body: some View {
        let tiles = tilePresentations
        let setup = setup
        let prominent = prominentAction(
            openSetTimer: session.openSetTimer, waitingForDone: waitingForDone, tiles: tiles.map(\.tile),
            showsLogInToDue: showsLogInToDue, isBatchRunning: coordinator.batch != nil,
            setupCanTrack: setup.map { $0.logins(locale: .current) != nil })
        let keys = PanelKeyContext(
            prominent: prominent, openSetTimer: session.openSetTimer, isEditingText: focus?.isTextField ?? false,
            tiles: tiles.map(\.tile.id), focusedTile: focus?.tile)
        let defaults = PanelDefaults(keys: keys)
        let showsPresets = !logins.isEmpty && !coordinator.model.state.presets.isEmpty
        let listHeights = panelListHeights(
            loginTiles: setup != nil
                ? [Double(setupRowsHeight)] : tiles.map { Double(loginTileHeights[$0.tile.id] ?? 0) },
            presetTiles: showsPresets ? presetTiles.map { Double(presetTileHeights[$0.id] ?? 0) } : [],
            spacing: Self.tileSpacing,
            room: session.maximumHeight.map { $0 - heightOutsideLists })
        VStack(alignment: .leading, spacing: 10) {
            ForEach(appModel.panelBanners, id: \.self) { banner in
                BannerView(banner: banner) { perform($0, on: banner) }
            }
            if let card = coordinator.batchCard {
                BatchCardView(card: card, coordinator: coordinator, defaults: defaults)
            }
            if let setup {
                SetupListView(
                    list: setupBinding(setup), rowsHeight: listHeights.logins, contentHeight: $setupRowsHeight,
                    defaults: defaults, focus: $focus, track: track, addCustomLogin: addCustomLogin)
            } else if logins.isEmpty {
                EmptyPanelView(foundNothing: session.foundNothing, defaults: defaults, addLogins: addLogins)
            } else {
                tileList(tiles, height: listHeights.logins, defaults: defaults, keys: keys)
            }
            if showsLogInToDue {
                Button("Log In to \(dueCount) Due") {
                    coordinator.logIn(coordinator.model.dueLogins(now: coordinator.now).map(\.id))
                }
                .prominent(defaults.prominent == .logInToDue)
                .returnKey(defaults.onReturn == .logInToDue)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            if showsPresets {
                Divider()
                presets(height: listHeights.presets)
                    .id(session.closings)
            }
            if let line = updater.status.line {
                Divider()
                HStack {
                    Text(line.text)
                    Spacer()
                    if line.showsView {
                        Button("View…") { updater.checkForUpdates() }
                    }
                }
            }
            Divider()
            footer
        }
        .padding()
        .frame(width: 320)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            heightOutsideLists = height - listHeights.logins - listHeights.presets
        }
        .onChange(of: appModel.panelBanners) { _, banners in session.show(banners) }
        .onChange(of: session.showings) { focus = tiles.first.map { .tile($0.tile.id) } }
        .onChange(of: tiles.map { RingSighting(login: $0.login, tile: $0.tile) }) { _, sightings in
            // With the panel closed, a sighting would use up a sweep nobody sees.
            guard session.isOpen, session.prepareSweeps(sightings) else { return }
            Task { session.playSweeps() }
        }
        .task(id: EmptyPanelTrigger(opening: session.openings, hasNoLogins: logins.isEmpty)) {
            await discoverForEmptyPanel()
        }
    }

    /// With no login tracked, what discovery finds in the config files, read again for each
    /// opening and whenever the last login goes.
    private func discoverForEmptyPanel() async {
        guard logins.isEmpty else { return }
        let opening = session.openings
        session.emptyPanelReadStarted()
        let found = await coordinator.discoverCandidates()
        guard !Task.isCancelled else { return }
        session.showDiscovery(SetupList(found: found), forOpening: opening)
    }

    /// The session's setup list, `shown` once it is gone; an edit arriving after the panel closed
    /// brings no list back.
    private func setupBinding(_ shown: SetupList) -> Binding<SetupList> {
        Binding(
            get: { session.setup ?? shown },
            set: { if session.setup != nil { session.setup = $0 } })
    }

    private func track(_ logins: [Login]) {
        for login in logins { coordinator.addLogin(login) }
    }

    /// The tiles, new for each opening of the panel, so a form or output left open doesn't come back.
    private func tileList(
        _ tiles: [(login: Login, tile: TilePresentation)], height: Double, defaults: PanelDefaults,
        keys: PanelKeyContext
    ) -> some View {
        FocusFollowingList(height: height, focus: focus) {
            VStack(spacing: Self.tileSpacing) {
                ForEach(tiles, id: \.tile.id) { entry in
                    TileView(
                        login: entry.login, tile: entry.tile, coordinator: coordinator, session: session,
                        defaults: defaults, focus: $focus)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: {
                        loginTileHeights[entry.tile.id] = $0
                    }
                }
            }
            .onMoveCommand { move($0, keys: keys) }
        }
        .id(session.closings)
    }

    /// The up and down arrows move focus between the tiles.
    private func move(_ direction: MoveCommandDirection, keys: PanelKeyContext) {
        let key: PanelKey
        switch direction {
        case .up: key = .moveUp
        case .down: key = .moveDown
        default: return
        }
        if case .focusTile(let id) = panelKeyResponse(to: key, in: keys) { focus = .tile(id) }
    }

    private func perform(_ action: BannerAction, on banner: Banner) {
        switch action {
        case .showInFinder:
            if case .stateSetAside(let backup) = banner { NSWorkspace.shared.activateFileViewerSelecting([backup]) }
        case .dismiss: coordinator.dismissLoadNotice()
        case .tryAgain: coordinator.retrySave()
        case .openNotificationSettings: NSWorkspace.shared.open(AppLinks.notificationSettings)
        }
    }

    private func presets(height: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Presets")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            FocusFollowingList(height: height, focus: focus) {
                VStack(spacing: Self.tileSpacing) {
                    ForEach(presetTiles) { tile in
                        PresetTileView(tile: tile, focus: $focus) { logIn(toPreset: tile.id) }
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: {
                                presetTileHeights[tile.id] = $0
                            }
                    }
                }
            }
        }
    }

    private func logIn(toPreset id: UUID) {
        guard let preset = coordinator.model.state.presets.first(where: { $0.id == id }) else { return }
        coordinator.logIn(coordinator.model.logins(in: preset).map(\.id))
    }

    private var presetTiles: [PresetTile] {
        coordinator.model.state.presets.map { preset in
            presetTile(for: preset, logins: coordinator.model.logins(in: preset), locale: .current)
        }
    }

    private var footer: some View {
        HStack {
            FooterIconButton(title: "Settings…", systemImage: "gear", action: openSettings)
            Spacer()
            FooterIconButton(title: "Quit PrinceClockIn", systemImage: "power") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}

/// One of the panel's lists, `height` tall, scrolling past that and following keyboard focus to
/// the control `panelFocus` named.
private struct FocusFollowingList<Content: View>: View {
    let height: Double
    let focus: PanelFocus?
    @ViewBuilder let content: Content

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView { content }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: height)
                // Else Tab sorts the clipped tiles, by position, among the controls under the list.
                .focusSection()
                // A scroll view doesn't scroll to keyboard focus by itself.
                .onChange(of: focus) { _, focused in
                    if let focused { scroller.scrollTo(focused) }
                }
        }
    }
}

/// A footer button: a plain secondary symbol whose whole 30 pt square takes the click, with its
/// title as the VoiceOver label and help tag.
private struct FooterIconButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 30, height: 30)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .accessibilityLabel(title)
        .help(title)
    }
}

/// What the panel keeps for one opening: its tiles' order and the height its screen leaves it, both
/// taken as it opens, what discovery found while no login is tracked, with the setup list's ticks
/// and lengths, the open Set Timer and its drafts, and whether the Notifications off banner was on
/// screen. Closing the panel clears it and counts the closing, which gives the tiles new state for
/// the next opening; each showing is counted too, for the focus it starts with.
@MainActor
@Observable
final class PanelSession {
    /// The line in Set Timer that says how long its draft is kept.
    static let setTimerNote = "This form is kept until the panel closes."

    private(set) var order: [UUID] = []
    /// The most height the panel can take on the screen it opens on, if known.
    private(set) var maximumHeight: Double?
    /// Discovery answered and found no login, for the empty panel to say.
    private(set) var foundNothing = false
    /// What the setup list offers and holds; `nil` until discovery finds a login.
    var setup: SetupList?
    /// The login whose Set Timer is open; one at a time.
    private(set) var openSetTimer: UUID?
    /// Each login's Set Timer draft. Opening another login's form keeps this one's draft, so a
    /// click elsewhere in the panel loses nothing; only Cancel, Set and closing the panel discard it.
    var setTimerDrafts: [UUID: SetTimerDraft] = [:]
    /// Each login's session length field text while it is edited, until the panel closes.
    var sessionLengthDrafts: [UUID: SessionLengthFieldDraft] = [:]
    private(set) var openings = 0
    private(set) var showings = 0
    private(set) var closings = 0
    /// The logins whose ring is drawn empty until `playSweeps()`.
    private(set) var awaitingSweep: Set<UUID> = []
    /// Kept across closings, so a login made while the panel was closed sweeps at its next opening.
    @ObservationIgnored private var ringSightings = RingSightings()
    @ObservationIgnored private var notificationsBanner = NotificationsBannerSighting()

    func open(order: [UUID], maximumHeight: Double?) {
        self.order = order
        self.maximumHeight = maximumHeight
        openings += 1
        notificationsBanner.panelOpened()
    }

    /// From `open` until `close`.
    var isOpen: Bool { closings < openings }

    /// Records the rings the panel shows now, and holds empty those that are to sweep. Returns
    /// whether any is newly to sweep.
    @discardableResult
    func prepareSweeps(_ sightings: [RingSighting]) -> Bool {
        let sweeping = ringSightings.show(sightings)
        awaitingSweep.formUnion(sweeping)
        return !sweeping.isEmpty
    }

    /// Lets the held rings sweep to their values; call once they are on screen empty.
    func playSweeps() {
        awaitingSweep = []
    }

    /// The panel is on screen and its window key.
    func didShow() {
        showings += 1
    }

    /// A new discovery read for the empty panel started, so no earlier answer shows while it runs.
    func emptyPanelReadStarted() {
        foundNothing = false
        setup = nil
    }

    /// Discovery's answer for the empty panel, which arrives after the panel opens; one for an
    /// earlier opening, or arriving after the panel closed, is dropped.
    func showDiscovery(_ setup: SetupList?, forOpening opening: Int) {
        guard opening == openings, isOpen else { return }
        foundNothing = setup == nil
        self.setup = setup
    }

    /// This opening read the notification permission, and the panel shows `banners`.
    func permissionRefreshed(showing banners: [Banner]) {
        notificationsBanner.permissionRefreshed(showing: banners)
    }

    /// The panel's banners changed to `banners`.
    func show(_ banners: [Banner]) {
        notificationsBanner.panelShows(banners)
    }

    /// Opens Set Timer on login `id`, with its draft from earlier in this opening, else `newDraft`.
    func openSetTimer(for id: UUID, newDraft: () -> SetTimerDraft) {
        if setTimerDrafts[id] == nil { setTimerDrafts[id] = newDraft() }
        openSetTimer = id
    }

    /// Cancel or Set on login `id`'s Set Timer: closes it and discards its draft.
    func closeSetTimer(for id: UUID) {
        setTimerDrafts[id] = nil
        if openSetTimer == id { openSetTimer = nil }
    }

    /// Returns whether the Notifications off banner was on screen during this opening, once its
    /// permission was read.
    func close() -> Bool {
        openSetTimer = nil
        setTimerDrafts = [:]
        sessionLengthDrafts = [:]
        foundNothing = false
        setup = nil
        closings += 1
        return notificationsBanner.panelClosed()
    }
}

extension RingSighting {
    init(login: Login, tile: TilePresentation) {
        self.init(id: login.id, ring: tile.ring, loginTime: login.loginTime)
    }
}

/// When the panel discovers logins for its empty state: once per opening, and again when the last
/// login goes while it is open.
private struct EmptyPanelTrigger: Equatable {
    let opening: Int
    let hasNoLogins: Bool
}

/// No login tracked and no setup list: the system's empty state, saying so once discovery found
/// nothing, and Add Logins….
private struct EmptyPanelView: View {
    let foundNothing: Bool
    let defaults: PanelDefaults
    let addLogins: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(EmptyPanel.title, systemImage: "clock")
        } description: {
            if foundNothing { Text(EmptyPanel.nothingFoundMessage) }
        } actions: {
            Button("Add Logins…", action: addLogins)
                .prominent(defaults.prominent == .addLogins)
                .returnKey(defaults.onReturn == .addLogins)
        }
    }
}

private struct BannerView: View {
    let banner: Banner
    let perform: (BannerAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(banner.lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
            HStack {
                Spacer()
                ForEach(banner.actions, id: \.self) { action in
                    Button(action.title) { perform(action) }
                }
            }
        }
        .font(.callout)
    }
}

/// A preset's tile, drawn as a login tile is: one button over the whole tile, its logins under its
/// name, and Log In under the pointer. An empty preset's tile is dimmed and takes no click. Its
/// help tag is also its VoiceOver hint.
private struct PresetTileView: View {
    let tile: PresetTile
    let focus: FocusState<PanelFocus?>.Binding
    let logIn: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: logIn) {
            HStack(spacing: 8) {
                Image(systemName: "rectangle.stack")
                    .imageScale(.large)
                    .foregroundStyle(Color.secondary)
                    .frame(width: TimerRing.diameter)
                VStack(alignment: .leading, spacing: 1) {
                    Text(tile.title)
                    Text(tile.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .truncationMode(.tail)
                Spacer(minLength: 4)
                if isHovered {
                    LogInLabel(isProminent: false)
                        .fixedSize()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(TileButtonStyle())
        .disabled(!tile.isEnabled)
        .onHover { isHovered = $0 && tile.isEnabled }
        .tileFrame(tileFill(colour: nil, isHovered: isHovered))
        .help(tile.helpTag)
        .accessibilityLabel(tile.accessibilityLabel)
        .panelFocus(focus, equals: .preset(tile.id))
    }
}

/// The running batch: which login runs and what to do, or the custom login waiting for Done.
private struct BatchCardView: View {
    let card: BatchCard
    let coordinator: Coordinator
    let defaults: PanelDefaults

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            switch card {
            case .running(let title, let progress, let instruction, let failures):
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                        .font(.headline)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    Text(progress)
                        .monospacedDigit()
                        .fixedSize()
                }
                if let failures {
                    Text(failures)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                if let instruction {
                    Text(instruction)
                        .fixedSize(horizontal: false, vertical: true)
                }
                buttons(done: nil)
            case .waitingForDone(let id, let title, let instruction):
                Text(title)
                    .font(.headline)
                Text(instruction)
                    .fixedSize(horizontal: false, vertical: true)
                buttons(done: id)
            }
        }
        .font(.callout)
    }

    /// Cancel All, and Done for custom login `done` when it waits.
    private func buttons(done: UUID?) -> some View {
        HStack {
            Spacer()
            Button("Cancel All") { coordinator.cancelBatch() }
            if let done {
                Button("Done") { coordinator.confirmCustomDone(id: done) }
                    .prominent(defaults.prominent == .done(id: done))
                    .returnKey(defaults.onReturn == .done(id: done))
            }
        }
        .buttonStyle(.bordered)
    }
}
