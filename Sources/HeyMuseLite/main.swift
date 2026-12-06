import AppKit
import ApplicationServices
import AVFoundation
import ServiceManagement
import SwiftUI
import HeyMuseCore
import HeyMuseWake

enum L {
    static var chinese: Bool { !CommandLine.arguments.contains("--preview-english") && Locale.preferredLanguages.first?.hasPrefix("zh") == true }
    static func text(_ zh: String, _ en: String) -> String { chinese ? zh : en }
}
struct WakeSettings: Codable {
    var enabled = false
    var sensitivity = 0.5
    var saverEnabled = false
    var stopThreshold = 20
    var resumeThreshold = 40
    var restoreOnAC = true
}
@MainActor final class AppModel: ObservableObject {
    let store = Store()
    lazy var calls = CallEngine(store: store)
    let listener = WakeListener()
    let powerObserver = PowerObserver()
    @Published var settings = WakeSettings()
    @Published var status = "stopped"
    @Published var micPermission = AVCaptureDevice.authorizationStatus(for: .audio)
    @Published var accessibility = AXIsProcessTrusted()
    @Published var power = PowerSnapshot.read()
    @Published var loginStatus = SMAppService.mainApp.status
    @Published var callBusy = false
    @Published var confirmingCallEnd = false
    @Published var detail = ""
    @Published var callPhase: CallState = .ready
    var refreshMenu: (() -> Void)?
    private var policy = ListeningPolicy()
    private var callGate = CallActivityGate()
    private var suspended = false
    private var callUnknown = false
    private var startingCall = false
    private var callTask: Task<Void, Never>?
    private var failures = ListeningFailures()
    private var desired = false
    private var lastWake = Date.distantPast
    private var transition: Task<Void, Never>?
    private var monitor: Timer?
    private var observers: [NSObjectProtocol] = []
    private var routeRestart: Task<Void, Never>?
    private var modelURL: URL { Bundle.main.resourceURL!.appendingPathComponent("WakeModel") }
    private var settingsURL: URL { AppPaths.root.appendingPathComponent("independent-wake.json") }
    init() {
        if let data = try? Data(contentsOf: settingsURL), let saved = try? JSONDecoder().decode(WakeSettings.self, from: data) { settings = saved }
        settings.sensitivity = min(1, max(0, settings.sensitivity))
        if !(1...99).contains(settings.stopThreshold) || !(2...100).contains(settings.resumeThreshold) || settings.stopThreshold >= settings.resumeThreshold { settings.stopThreshold = 20; settings.resumeThreshold = 40 }
        listener.onState = { [weak self] value in
            guard let self else { return }; self.status = value
            self.store.log("independent_listener_state", value)
            if !["stopped", "loading", "listening"].contains(value) { self.failures.recordCapture(value); self.desired = false; self.detail = value }
            self.refreshMenu?()
        }
        listener.onWake = { [weak self] in self?.wakeDetected() }
        powerObserver.onChange = { [weak self] value in self?.power = value; self?.reconcile() }
        calls.onState = { [weak self] phase, code in self?.callPhase = phase; self?.detail = code }
    }
    func start() {
        powerObserver.start()
        let workspace = NSWorkspace.shared.notificationCenter
        observers.append(workspace.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.suspended = true; self?.callTask?.cancel(); self?.reconcile() } })
        let museBundleID = CallEngine.museBundleID
        observers.append(workspace.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.bundleIdentifier == museBundleID else { return }
            MainActor.assumeIsolated { self?.museDidExit() }
        })
        observers.append(workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.suspended = false; self?.refresh() } })
        observers.append(NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: nil, queue: .main) { [weak self] notification in
            MainActor.assumeIsolated {
                guard let self, self.listener.needsReconfiguration(notification.object) else { return }; self.routeRestart?.cancel()
                self.routeRestart = Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    guard !Task.isCancelled else { return }; self.reconcile(force: true)
                }
            }
        })
        monitor = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
        refresh()
    }
    func save() {
        do { try AppPaths.ensure(); try JSONEncoder().encode(settings).write(to: settingsURL, options: .atomic) }
        catch { detail = "settings_save_failed" }
    }
    func changed(restart: Bool = false) { save(); failures.reset(); refresh(restart: restart) }
    func refresh(restart: Bool = false) {
        micPermission = AVCaptureDevice.authorizationStatus(for: .audio); accessibility = AXIsProcessTrusted(); loginStatus = SMAppService.mainApp.status
        if !settings.enabled {
            callTask?.cancel()
        }
        if !startingCall {
            if settings.enabled, accessibility, let muse = NSRunningApplication.runningApplications(withBundleIdentifier: CallEngine.museBundleID).first {
                let activity = MuseAccessibility.activity(pid: muse.processIdentifier)
                let allowed = callGate.allowsListening(busy: activity == .unknown ? nil : activity == .busy, now: Date().timeIntervalSinceReferenceDate)
                callBusy = !allowed && activity != .unknown; callUnknown = activity == .unknown
                confirmingCallEnd = activity == .idle && !allowed
            } else {
                let allowed = callGate.allowsListening(busy: false, now: Date().timeIntervalSinceReferenceDate)
                callBusy = !allowed; callUnknown = false; confirmingCallEnd = !allowed
            }
        }
        reconcile(force: restart)
    }
    private func museDidExit() {
        // An explicit app exit is different from transient input/AX loss.
        // Do not relaunch immediately or erase an unrelated capture safety fault.
        callTask?.cancel()
        lastWake = .distantPast
        failures.recordCall("muse_exited_retry_ready")
        store.log("muse_exited_recover_listening")
        refresh()
    }
    func reconcile(force: Bool = false) {
        policy.saverEnabled = settings.saverEnabled; policy.stopThreshold = settings.stopThreshold; policy.resumeThreshold = settings.resumeThreshold; policy.restoreOnAC = settings.restoreOnAC
        policy.update(percent: power.percent, onAC: power.onAC)
        let allowed = settings.enabled && micPermission == .authorized && accessibility && !suspended && !callBusy && !callUnknown && !startingCall && policy.batteryAllowsListening && !failures.blocksListening
        if allowed { detail = failures.call ?? "" }
        if !allowed {
            if !settings.enabled { detail = "" }
            else if micPermission != .authorized { detail = "microphone_permission_required" }
            else if !accessibility { detail = "accessibility_required" }
            else if suspended { detail = "sleeping" }
            else if startingCall { /* Keep the actual launch/connection phase. */ }
            else if callBusy { detail = "paused_for_call" }
            else if callUnknown && !failures.blocksListening { detail = "muse_state_unknown" }
            else if !policy.batteryAllowsListening { detail = "paused_for_battery" }
        }
        guard allowed != desired || force else { refreshMenu?(); return }
        desired = allowed; transition?.cancel()
        transition = Task { await listener.setEnabled(allowed, modelURL: modelURL, sensitivity: Float(settings.sensitivity)) }; refreshMenu?()
    }
    func microphoneAccess() {
        Task {
            if micPermission == .notDetermined { _ = await AVCaptureDevice.requestAccess(for: .audio) }
            else if micPermission != .authorized { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!) }
            refresh()
        }
    }
    func accessibilityAccess() { AX.requestPermission(); SystemSettings.accessibility() }
    func setLogin(_ enabled: Bool) {
        do { if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
        catch { detail = "login_registration_failed" }
        loginStatus = SMAppService.mainApp.status
        if loginStatus == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
    func wakeDetected() {
        guard desired, listener.capturing, !startingCall, !callBusy, Date().timeIntervalSince(lastWake) >= 10 else { return }
        failures.clearCall()
        lastWake = Date(); startingCall = true; callPhase = .launching; detail = "launching_muse"; desired = false; store.log("independent_wake_detected"); transition?.cancel()
        _ = callGate.allowsListening(busy: true, now: Date().timeIntervalSinceReferenceDate)
        callTask = Task {
            await listener.setEnabled(false, modelURL: modelURL, sensitivity: Float(settings.sensitivity))
            // HAL input release can lag engine.stop(). Do not open Muse's input
            // until this process has disappeared from active input clients.
            let deadline = Date().addingTimeInterval(2)
            var consecutiveClear = 0
            while Date() < deadline && consecutiveClear < 3 {
                let input = MicrophoneActivity.read()
                if input.available && !input.activeClients.contains(where: { $0.pid == ProcessInfo.processInfo.processIdentifier }) { consecutiveClear += 1 }
                else { consecutiveClear = 0 }
                try? await Task.sleep(nanoseconds: 75_000_000)
            }
            guard consecutiveClear == 3 else {
                startingCall = false; failures.recordCapture("microphone_release_unverified"); detail = "microphone_release_unverified"
                store.log("microphone_release_unverified"); return
            }
            store.log("microphone_release_confirmed")
            guard !Task.isCancelled, settings.enabled, !suspended else { startingCall = false; refresh(); return }
            let result = await calls.start(); startingCall = false
            if !Task.isCancelled && ![CallEngine.Outcome.connected, .alreadyConnecting, .alreadyInCall].contains(result) { if detail.isEmpty { detail = "call_" + result.rawValue }; failures.recordCall(detail) }
            refresh()
        }
    }
    var title: String {
        if startingCall && callPhase == .launching { return L.text("正在启动并准备 Muse · 监听暂停", "Preparing Muse · Listening paused") }
        if startingCall && callPhase == .connecting { return L.text("正在连接 Muse · 监听暂停", "Connecting Muse · Listening paused") }
        if status == "listening" { return L.text("正在监听", "Listening") }
        if status == "loading" { return L.text("正在加载离线模型", "Loading offline model") }
        if confirmingCallEnd { return L.text("正在确认通话结束 · 监听暂停", "Confirming call ended · Listening paused") }
        if startingCall || callBusy { return L.text("通话中 · 监听已暂停", "In call · Listening paused") }
        if settings.enabled && !policy.batteryAllowsListening { return L.text("低电量 · 监听已停止", "Low battery · Listening stopped") }
        if failures.blocksListening { return L.text("需要检查", "Needs attention") }
        if settings.enabled && (micPermission != .authorized || !accessibility) { return L.text("请完成系统授权", "System permission required") }
        if callUnknown { return L.text("Muse 状态待确认 · 监听已暂停", "Muse state unknown · Listening paused") }
        return L.text("监听已关闭", "Listening off")
    }
    func shutdown() {
        monitor?.invalidate(); powerObserver.stop(); transition?.cancel(); routeRestart?.cancel()
        callTask?.cancel()
        for observer in observers { NSWorkspace.shared.notificationCenter.removeObserver(observer); NotificationCenter.default.removeObserver(observer) }
    }
}
@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let model = AppModel()
    var window: NSWindow?
    var statusItem: NSStatusItem?
    func applicationDidFinishLaunching(_ notification: Notification) {
        if CommandLine.arguments.contains("--integration-test"), CommandLine.arguments.contains("--diagnostic-snapshot") {
            struct Snapshot: Encodable {
                let accessibility: Bool
                let microphoneAuthorization: Int
                let microphone: MicrophoneSnapshot
            }
            let snapshot = Snapshot(accessibility: AXIsProcessTrusted(), microphoneAuthorization: AVCaptureDevice.authorizationStatus(for: .audio).rawValue, microphone: MicrophoneActivity.read())
            if let data = try? JSONEncoder().encode(snapshot) { print(String(decoding: data, as: UTF8.self)) }
            NSApp.terminate(nil); return
        }
        installApplicationMenu()
        model.refreshMenu = { [weak self] in self?.updateMenu() }; updateMenu(); model.start(); showWindow()
    }
    private func installApplicationMenu() {
        let menu = NSMenu()
        let appItem = NSMenuItem(); menu.addItem(appItem)
        let appMenu = NSMenu(); appItem.submenu = appMenu
        let show = NSMenuItem(title: L.text("打开 HeyMuse Lite", "Open HeyMuse Lite"), action: #selector(showWindow), keyEquivalent: ","); show.target = self; appMenu.addItem(show)
        appMenu.addItem(.separator())
        let quit = NSMenuItem(title: L.text("退出 HeyMuse Lite", "Quit HeyMuse Lite"), action: #selector(quit), keyEquivalent: "q"); quit.target = self; appMenu.addItem(quit)
        NSApp.mainMenu = menu
    }
    func applicationDidBecomeActive(_ notification: Notification) { model.refresh() }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { showWindow(); return true }
    func applicationWillTerminate(_ notification: Notification) { model.shutdown() }
    @objc func showWindow() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 720), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            w.title = "HeyMuse Lite"; w.minSize = NSSize(width: 660, height: 640); w.contentView = NSHostingView(rootView: RootView(model: model)); w.delegate = self; w.isReleasedWhenClosed = false; w.center(); window = w
        }
        window?.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
    }
    func updateMenu() {
        if statusItem == nil { statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength) }
        statusItem?.button?.image = NSImage(systemSymbolName: model.listener.capturing ? "waveform" : "mic.slash", accessibilityDescription: "HeyMuse Lite")
        let menu = NSMenu(); let state = NSMenuItem(title: model.title, action: nil, keyEquivalent: ""); state.isEnabled = false; menu.addItem(state); menu.addItem(.separator())
        let toggle = NSMenuItem(title: model.settings.enabled ? L.text("关闭语音唤醒", "Turn Voice Wake Off") : L.text("开启语音唤醒", "Turn Voice Wake On"), action: #selector(toggleWake), keyEquivalent: ""); toggle.target = self; menu.addItem(toggle)
        let open = NSMenuItem(title: L.text("打开 HeyMuse Lite", "Open HeyMuse Lite"), action: #selector(showWindow), keyEquivalent: ""); open.target = self; menu.addItem(open); menu.addItem(.separator())
        let quit = NSMenuItem(title: L.text("退出", "Quit"), action: #selector(quit), keyEquivalent: "q"); quit.target = self; menu.addItem(quit); statusItem?.menu = menu
    }
    @objc func toggleWake() { model.settings.enabled.toggle(); model.changed() }
    @objc func quit() { NSApp.terminate(nil) }
}
MainActor.assumeIsolated {
    let app = NSApplication.shared; app.setActivationPolicy(.accessory)
    let delegate = AppDelegate(); app.delegate = delegate; app.run(); withExtendedLifetime(delegate) {}
}
