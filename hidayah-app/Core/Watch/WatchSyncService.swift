//
//  WatchSyncService.swift
//  hidayah-app
//

import Foundation
import WatchConnectivity

/// The iPhone side of the Watch link. Sends the tracker and the prayer times
/// to the Watch after every change and applies completions the Watch asks for. iPhone only.
@MainActor
final class WatchSyncService: NSObject {
    static let shared = WatchSyncService(
        session: !AppEnvironment.isRunningUnitTests && WCSession.isSupported()
            ? .default
            : nil
    )

    private let session: WCSession?
    private let now: () -> Date
    private weak var taskManager: TaskManager?
    private var lastSentSnapshot: WatchTrackerSnapshot?
    /// The live rakaat session, kept in the application context beside the
    /// tracker so a Watch app opened mid-prayer catches up.
    private var rakaatPayload: [String: Any]?
    private weak var prayerManager: PrayerTimesManager?
    private var lastSentPrayerState: WatchPrayerState?
    var rakaatCommandHandler: ((RakaatCommand) -> Void)?

    init(
        session: WCSession?,
        now: @escaping () -> Date = Date.init
    ) {
        self.session = session
        self.now = now
        super.init()
    }

    /// Connects to `taskManager` and starts the session.
    func start(taskManager: TaskManager) {
        self.taskManager = taskManager
        taskManager.onTrackerChange = { [weak self] in
            self?.sendSnapshot()
        }

        guard let session else { return }
        session.delegate = self
        session.activate()
    }

    /// Sends the prayer times too, whenever they change.
    func start(prayerManager: PrayerTimesManager) {
        self.prayerManager = prayerManager
        prayerManager.onChange = { [weak self] in
            self?.sendPrayerState()
        }
    }

    /// The prayer times for the Watch; nil while the feature is off.
    func makePrayerState() -> WatchPrayerState? {
        guard let prayerManager, prayerManager.isEnabled else { return nil }
        return WatchPrayerState(
            schedule: prayerManager.schedule?.window(from: now(), days: WatchPrayerState.days)
        )
    }

    private var prayerPayload: [String: Any] {
        makePrayerState().flatMap(WatchMessage.payload(for:)) ?? [:]
    }

    /// What a Watch asking for a snapshot gets back.
    private func snapshotReply() -> [String: Any] {
        let tracker = makeSnapshot().flatMap(WatchMessage.payload(for:)) ?? [:]
        return tracker.merging(prayerPayload) { current, _ in current }
    }

    private func sendPrayerState() {
        let state = makePrayerState()
        guard state != lastSentPrayerState,
              let session,
              session.activationState == .activated,
              session.isPaired,
              session.isWatchAppInstalled else {
            return
        }

        let tracker = makeSnapshot().flatMap(WatchMessage.payload(for:)) ?? [:]
        do {
            try session.updateApplicationContext(context(with: tracker))
            lastSentPrayerState = state
        } catch {
            #if DEBUG
            print("Watch context update failed: \(error.localizedDescription)")
            #endif
        }
    }

    /// Applies a completion from the Watch, then always answers with a fresh
    /// snapshot so the Watch drops the tap whether or not it took effect.
    func handle(_ completion: WatchTaskCompletion) {
        guard let taskManager else { return }
        let changed = taskManager.setTaskCompletion(
            taskID: completion.taskID,
            isCompleted: completion.isCompleted,
            dayKey: completion.dayKey
        )
        if !changed {
            sendSnapshot(force: true)
        }
    }

    func makeSnapshot() -> WatchTrackerSnapshot? {
        guard let taskManager else { return nil }
        return Self.makeSnapshot(from: taskManager, now: now())
    }

    static func makeSnapshot(
        from taskManager: TaskManager,
        now: Date
    ) -> WatchTrackerSnapshot {
        let nextDayStart = TrackerDayKey.nextDayStart(after: now)
        return WatchTrackerSnapshot(
            dayKey: taskManager.activeDayKey ?? TrackerDayKey.today(now: now),
            tasks: taskManager.orderedTasks,
            currentStreak: taskManager.stats.currentStreak,
            nextDayStart: nextDayStart,
            nextDayKey: nextDayStart.map { TrackerDayKey.today(now: $0) },
            nextDayEnd: nextDayStart.flatMap { TrackerDayKey.nextDayStart(after: $0) },
            generatedAt: now,
            level: taskManager.stats.level
        )
    }

    private func sendSnapshot(force: Bool = false) {
        guard let session,
              session.activationState == .activated,
              session.isPaired,
              session.isWatchAppInstalled,
              let snapshot = makeSnapshot(),
              force || !snapshot.hasSameContent(as: lastSentSnapshot),
              let payload = WatchMessage.payload(for: snapshot) else {
            return
        }

        do {
            // The latest context survives until the Watch app next runs.
            try session.updateApplicationContext(context(with: payload))
            lastSentSnapshot = snapshot
        } catch {
            #if DEBUG
            print("Watch context update failed: \(error.localizedDescription)")
            #endif
        }

        // Context delivery can lag; a live message reaches an open app now.
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }
    }
}

extension WatchSyncService: RakaatWatchLink {
    var isWatchReachable: Bool {
        guard let session else { return false }
        return session.activationState == .activated
            && session.isWatchAppInstalled
            && session.isReachable
    }

    func sendRakaat(_ state: RakaatLiveState) {
        guard let payload = WatchMessage.payload(for: state) else { return }
        rakaatPayload = payload

        guard let session,
              session.activationState == .activated,
              session.isPaired,
              session.isWatchAppInstalled else {
            return
        }

        // A live message reaches an open Watch app at once, which the
        // haptic cues need.
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }

        let snapshotPayload = lastSentSnapshot.flatMap(WatchMessage.payload(for:)) ?? [:]
        try? session.updateApplicationContext(context(with: snapshotPayload))
    }

    /// The whole application context: `payload` plus the rakaat session and
    /// the prayer times. Each update replaces the context, so all go in
    /// every time.
    private func context(with payload: [String: Any]) -> [String: Any] {
        payload
            .merging(rakaatPayload ?? [:]) { current, _ in current }
            .merging(prayerPayload) { current, _ in current }
    }

    /// Applies a correction the Watch sent for the live rakaat session.
    func handle(_ command: RakaatCommand) {
        rakaatCommandHandler?(command)
    }
}

extension WatchSyncService: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor in
            self.sendSnapshot(force: true)
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // The user switched watches; start talking to the new one.
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.sendSnapshot(force: true)
        }
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveUserInfo userInfo: [String: Any] = [:]
    ) {
        if let command = WatchMessage.rakaatCommand(from: userInfo) {
            Task { @MainActor in
                self.handle(command)
            }
            return
        }
        guard let completion = WatchMessage.completion(from: userInfo) else { return }
        Task { @MainActor in
            self.handle(completion)
        }
    }

    /// A message sent without a reply handler arrives here, not in the
    /// variant below. Without this method WatchConnectivity drops it.
    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any]
    ) {
        if let command = WatchMessage.rakaatCommand(from: message) {
            Task { @MainActor in
                self.handle(command)
            }
            return
        }
        guard let completion = WatchMessage.completion(from: message) else { return }
        Task { @MainActor in
            self.handle(completion)
        }
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        if let command = WatchMessage.rakaatCommand(from: message) {
            Task { @MainActor in
                self.handle(command)
                replyHandler([:])
            }
            return
        }

        if let completion = WatchMessage.completion(from: message) {
            // Reply with the result so the Watch can settle the tap now.
            Task { @MainActor in
                self.handle(completion)
                let payload = self.makeSnapshot().flatMap(WatchMessage.payload(for:))
                replyHandler(payload ?? [:])
            }
            return
        }

        guard message[WatchMessage.requestSnapshotKey] != nil else {
            replyHandler([:])
            return
        }
        Task { @MainActor in
            replyHandler(self.snapshotReply())
        }
    }
}
