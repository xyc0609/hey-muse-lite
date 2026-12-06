import AppKit
import ApplicationServices
import Foundation

public enum AX {
    public static func value(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var result: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, attribute as CFString, &result) == .success ? result : nil
    }
    public static func text(_ element: AXUIElement, _ attribute: String) -> String {
        value(element, attribute) as? String ?? ""
    }
    public static func children(_ element: AXUIElement) -> [AXUIElement] {
        value(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
    }
    public static func press(_ element: AXUIElement) -> AXError {
        AXUIElementPerformAction(element, kAXPressAction as CFString)
    }
    public static func supportsPress(_ element: AXUIElement) -> Bool {
        var names: CFArray?
        return AXUIElementCopyActionNames(element, &names) == .success &&
            (names as? [String])?.contains(kAXPressAction) == true
    }
    public static func requestPermission() {
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
    }
}

public enum MuseLabels {
    // Chinese labels were measured on Muse 14.1. English candidates remain subject to live verification.
    public static let call = Set(["呼叫助手", "Call assistant", "Call Assistant"])
    public static let end = Set(["结束语音通话", "End voice call", "End Voice Call", "结束通话", "End call", "End Call"])
    // Observed on Muse 14.1's separate native picture-in-picture call window.
    public static let pictureInPictureEndID = "voice-call-end-control"
    public static let connecting = Set(["语音通话正在连接", "Voice call connecting", "Connecting voice call"])
    public static let inCall = Set(["语音通话进行中", "Voice call in progress"])
    public static let chatNavigation = Set(["聊天", "Chat"])
    public static let transcript = Set(["聊天消息", "Chat messages", "Chat Messages"])
}

public struct MuseSnapshot {
    public var callButtons: [AXUIElement] = []
    public var endButtons: [AXUIElement] = []
    public var connecting = false
    public var inCall = false
    public var interfaceReady = false
    public var documentLoaded: Bool?
    public var composerReady: Bool?
    public var interfaceBusy = false
    public var complete = true
    public var visited = 0
    public var busy: Bool { connecting || inCall || !endButtons.isEmpty }
    public var canStart: Bool { complete && interfaceReady && !interfaceBusy && documentLoaded != false && composerReady != false && !busy && callButtons.count == 1 }
}

public enum MuseAccessibility {
    public enum Activity: Sendable { case idle, busy, unknown }

    /// Background monitoring deliberately excludes the entire web/chat tree.
    /// The full snapshot is reserved for an actual bounded call request.
    public static func activity(pid: pid_t) -> Activity {
        let input = MicrophoneActivity.read()
        if input.available, input.activeClients.contains(where: { $0.pid == pid }) { return .busy }
        let root = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(root, 0.04)
        guard let windows = AX.value(root, kAXWindowsAttribute) as? [AXUIElement], !windows.isEmpty, windows.count <= 8 else { return .unknown }
        for window in windows {
            if AX.text(window, kAXIdentifierAttribute) == "VoiceCallPictureInPicture" { return .busy }
        }
        var stack = windows.map { ($0, 0) }, count = 0
        let deadline = Date().addingTimeInterval(0.15)
        var idleSeen = false
        while let (element, depth) = stack.popLast() {
            guard count < 60, depth < 10, Date() < deadline else { return .unknown }
            count += 1; AXUIElementSetMessagingTimeout(element, 0.04)
            let role = AX.text(element, kAXRoleAttribute)
            if role == "AXWebArea" || role == "AXHTMLContent" { continue }
            if role == kAXButtonRole {
                let id = AX.text(element, kAXIdentifierAttribute)
                if id == MuseLabels.pictureInPictureEndID { return .busy }
                let title = AX.text(element, kAXTitleAttribute), description = AX.text(element, kAXDescriptionAttribute)
                if MuseLabels.end.contains(title) || MuseLabels.end.contains(description) { return .busy }
                if MuseLabels.call.contains(title) || MuseLabels.call.contains(description) { idleSeen = true }
            }
            // Last native toolbar children are visited first; no transcript access.
            stack.append(contentsOf: AX.children(element).map { ($0, depth + 1) })
        }
        return idleSeen ? .idle : .unknown
    }

    /// Only the exact native confirmation measured on this Muse version is eligible.
    /// Called only after this request has pressed the call button; never accepts an unrelated alert.
    public static func callConfirmation(pid: pid_t) -> AXUIElement? {
        let root = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(root, 0.5)
        let roots = (AX.value(root, kAXWindowsAttribute) as? [AXUIElement] ?? []) + AX.children(root)
        var stack = roots.map { ($0, 0, false) }
        var visited: [AXUIElement] = []
        var candidates: [AXUIElement] = []
        var questionSeen = false
        var explanationSeen = false
        let deadline = Date().addingTimeInterval(1)
        while let (element, depth, parentModal) = stack.popLast(), visited.count < 180, Date() < deadline {
            guard depth < 14, !visited.contains(where: { CFEqual($0, element) }) else { continue }
            visited.append(element)
            let role = AX.text(element, kAXRoleAttribute)
            let subrole = AX.text(element, kAXSubroleAttribute)
            let title = AX.text(element, kAXTitleAttribute)
            let desc = AX.text(element, kAXDescriptionAttribute)
            if MuseLabels.transcript.contains(title) || MuseLabels.transcript.contains(desc) { continue }
            let modal = parentModal || ["AXSheet", "AXDialog"].contains(role) ||
                ["AXDialog", "AXSystemDialog"].contains(subrole) || ["警告", "Alert"].contains(desc)
            if modal {
                let labels = [title, desc, AX.text(element, kAXValueAttribute)]
                questionSeen = questionSeen || labels.contains { $0.contains("发起语音通话？") }
                explanationSeen = explanationSeen || labels.contains { $0.contains("Muse 将使用你的麦克风。") }
                if role == kAXButtonRole, labels.contains("发起通话"),
                   AX.text(element, kAXIdentifierAttribute) == "action-button-2",
                   AX.value(element, kAXEnabledAttribute) as? Bool != false, AX.supportsPress(element) { candidates.append(element) }
            }
            stack.append(contentsOf: AX.children(element).map { ($0, depth + 1, modal) })
        }
        guard questionSeen, explanationSeen else { return nil }
        return candidates.count == 1 ? candidates.first : nil
    }

    public static func snapshot(pid: pid_t) -> MuseSnapshot {
        let root = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(root, 0.8)
        var result = MuseSnapshot()
        // Search the main windows, never the menu bar or application history.
        var windows: CFTypeRef?
        guard AXUIElementCopyAttributeValue(root, kAXWindowsAttribute as CFString, &windows) == .success,
              let roots = windows as? [AXUIElement], !roots.isEmpty else {
            result.complete = false; return result
        }
        var stack = roots.map { ($0, 0) }
        var visited: [AXUIElement] = []
        let deadline = Date().addingTimeInterval(3)
        while let (element, depth) = stack.popLast() {
            guard result.visited < 650, depth < 20, Date() < deadline else { result.complete = false; continue }
            if visited.contains(where: { CFEqual($0, element) }) { continue }
            visited.append(element); result.visited += 1
            let role = AX.text(element, kAXRoleAttribute)
            guard !role.isEmpty else { result.complete = false; continue }
            let title = AX.text(element, kAXTitleAttribute)
            let description = AX.text(element, kAXDescriptionAttribute)
            // Do not descend into the transcript, even while a call is active.
            if MuseLabels.transcript.contains(title) || MuseLabels.transcript.contains(description) { continue }
            // Read exposed state only; never read/store the composer's contents.
            if ["AXWebArea", "AXHTMLContent"].contains(role) {
                let loaded = AX.value(element, "AXLoaded") as? Bool
                let progress = AX.value(element, "AXLoadingProgress") as? Double
                if let document = loaded ?? progress.map({ $0 >= 1 }) {
                    result.documentLoaded = result.documentLoaded == false ? false : document
                }
                result.interfaceBusy = result.interfaceBusy || AX.value(element, kAXElementBusyAttribute) as? Bool == true
            }
            if role == kAXTextAreaRole, AX.value(element, "AXIsEditable") as? Bool != false {
                result.composerReady = AX.value(element, kAXEnabledAttribute) as? Bool
            }
            // Muse15 exposes its contenteditable composer as a composite button.
            let composerLabel = title + " " + description
            if role == kAXButtonRole,
               (composerLabel.contains("消息") && composerLabel.contains("附加文件") && composerLabel.contains("发送")) ||
               (role == kAXButtonRole && composerLabel.contains("Message") && composerLabel.contains("Attach") && composerLabel.contains("Send")) {
                result.composerReady = AX.value(element, kAXEnabledAttribute) as? Bool
            }
            // Observe only the app's navigation control, never chat contents.
            if role == "AXLink", !Set([title, description, AX.text(element, kAXValueAttribute)]).isDisjoint(with: MuseLabels.chatNavigation) {
                result.interfaceReady = true
            }
            if role == kAXButtonRole {
                let labels = Set([title, description])
                if !labels.isDisjoint(with: MuseLabels.call) { result.callButtons.append(element) }
                if !labels.isDisjoint(with: MuseLabels.end) || AX.text(element, kAXIdentifierAttribute) == MuseLabels.pictureInPictureEndID { result.endButtons.append(element) }
            }
            if role == kAXStaticTextRole {
                let labels = Set([title, description, AX.text(element, kAXValueAttribute)])
                result.connecting = result.connecting || !labels.isDisjoint(with: MuseLabels.connecting)
                result.inCall = result.inCall || !labels.isDisjoint(with: MuseLabels.inCall)
            }
            var values: CFTypeRef?
            let error = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &values)
            if error == .success, let children = values as? [AXUIElement] {
                stack.append(contentsOf: children.reversed().map { ($0, depth + 1) })
            } else if ![AXError.success, .attributeUnsupported, .noValue].contains(error) {
                result.complete = false
            }
        }
        return result
    }

    public static func restoreWindows(pid: pid_t) {
        let root = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(root, 0.8)
        for window in AX.value(root, kAXWindowsAttribute) as? [AXUIElement] ?? [] {
            if AX.value(window, kAXMinimizedAttribute) as? Bool == true {
                _ = AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            }
            _ = AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        }
    }
}

@MainActor public final class CallEngine {
    public static let museBundleID = "com.meta.endo"
    public private(set) var running = false
    public var onState: ((CallState, String) -> Void)?
    private let store: Store
    public init(store: Store) { self.store = store }

    public static var museURL: URL? {
        let candidates = [NSRunningApplication.runningApplications(withBundleIdentifier: museBundleID).first?.bundleURL,
                          NSWorkspace.shared.urlForApplication(withBundleIdentifier: museBundleID),
                          FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Muse.app"),
                          URL(fileURLWithPath: "/Applications/Muse.app")]
        return candidates.compactMap { $0 }.first { Bundle(url: $0)?.bundleIdentifier == museBundleID }
    }

    public enum Outcome: String, Sendable { case connected, alreadyInCall, alreadyConnecting, duplicate, permissionRequired, failed }
    private func state(_ value: CallState, _ code: String) {
        store.log(code); onState?(value, code)
    }

    /// Production never presses an end-call control. Cleanup is exposed only by a separate, explicit integration test method.
    public func start() async -> Outcome {
        guard !running else { store.log("duplicate_in_process"); return .duplicate }
        running = true
        defer { running = false }
        let lock: ExecutionLock
        do { try AppPaths.ensure(); lock = try ExecutionLock(url: AppPaths.root.appendingPathComponent("call.lock")) }
        catch ExecutionLock.LockError.busy { store.log("duplicate_other_process"); return .duplicate }
        catch { state(.error, "execution_lock_unavailable"); return .failed }
        defer { withExtendedLifetime(lock) {} }
        guard !Task.isCancelled else { state(.error, "call_cancelled"); return .failed }
        guard AXIsProcessTrusted() else { state(.permissionRequired, "accessibility_required"); return .permissionRequired }
        guard let url = Self.museURL else { state(.setupRequired, "muse_not_installed"); return .failed }
        // Inspect before activation: an existing call is left alone.
        let existing = NSRunningApplication.runningApplications(withBundleIdentifier: Self.museBundleID).first
        let coldStart = existing == nil || existing?.isFinishedLaunching == false
        if let app = existing {
            let initial = MuseAccessibility.snapshot(pid: app.processIdentifier)
            if initial.inCall || !initial.endButtons.isEmpty { state(.inCall, "already_in_call"); return .alreadyInCall }
            if initial.connecting { state(.connecting, "already_connecting"); return .alreadyConnecting }
        }
        guard !Task.isCancelled else { state(.error, "call_cancelled"); return .failed }
        state(.launching, "launching_muse")
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true; configuration.addsToRecentItems = false
        configuration.allowsRunningApplicationSubstitution = false
        let application: NSRunningApplication
        do { application = try await NSWorkspace.shared.openApplication(at: url, configuration: configuration) }
        catch { state(.error, "muse_launch_failed"); return .failed }
        guard !Task.isCancelled else { state(.error, "call_cancelled"); return .failed }
        let pid = application.processIdentifier
        var restored = false
        state(.launching, coldStart ? "warming_up_muse" : "waiting_for_muse_ready")
        var warmup = MuseWarmup(startedAt: ProcessInfo.processInfo.systemUptime, coldStart: coldStart)
        var lastSignals = ""
        let readiness = await MuseReadiness.wait(timeout: 45) {
            guard !application.isTerminated else { return .terminated }
            guard application.isFinishedLaunching else { return .waiting }
            if !restored {
                restored = true
                MuseAccessibility.restoreWindows(pid: pid)
                _ = application.activate(options: [.activateAllWindows])
            }
            let snapshot = MuseAccessibility.snapshot(pid: pid)
            if snapshot.inCall || !snapshot.endButtons.isEmpty { return .inCall }
            if snapshot.connecting { return .connecting }
            let nativeReady = snapshot.complete && !snapshot.busy && snapshot.callButtons.count == 1 &&
                snapshot.callButtons.first.map { AX.value($0, kAXEnabledAttribute) as? Bool == true && AX.supportsPress($0) } == true
            let signals = "native=\(nativeReady);nav=\(snapshot.interfaceReady);loaded=\(snapshot.documentLoaded.map(String.init) ?? "unknown");input=\(snapshot.composerReady.map(String.init) ?? "unknown");busy=\(snapshot.interfaceBusy)"
            if signals != lastSignals { store.log("muse_ready_signals", signals); lastSignals = signals }
            guard warmup.ready(nativeControl: nativeReady, interface: snapshot.interfaceReady,
                               documentLoaded: snapshot.documentLoaded, composer: snapshot.composerReady,
                               busy: snapshot.interfaceBusy, now: ProcessInfo.processInfo.systemUptime) else { return .waiting }
            return .ready
        }
        switch readiness {
        case .inCall: state(.inCall, "already_in_call"); return .alreadyInCall
        case .connecting: state(.connecting, "already_connecting"); return .alreadyConnecting
        case .terminated: state(.error, "muse_exited_during_launch"); return .failed
        case .cancelled: state(.error, "call_cancelled"); return .failed
        case .timedOut, .waiting: state(.error, "muse_ready_timeout"); return .failed
        case .ready: break
        }
        store.log("muse_readiness_mode", warmup.usedObservedReadiness ? "observed_loaded_interactive" : "compatibility_grace")
        guard !Task.isCancelled else { state(.error, "call_cancelled"); return .failed }
        // Re-scan immediately before the sole allowed press to avoid a stale toggle.
        var snapshot = MuseAccessibility.snapshot(pid: pid)
        guard !Task.isCancelled else { state(.error, "call_cancelled"); return .failed }
        guard snapshot.canStart, let button = snapshot.callButtons.first,
              AX.value(button, kAXEnabledAttribute) as? Bool == true, AX.supportsPress(button) else {
            if snapshot.busy { state(.inCall, "call_became_busy"); return .alreadyInCall }
            state(.error, "call_control_changed"); return .failed
        }
        let started = Date()
        let pressResult = AX.press(snapshot.callButtons[0])
        state(.connecting, "call_requested")
        store.log("axpress_result", String(pressResult.rawValue))
        // Even cannotComplete may mean a modal callback succeeded. Observe, never blindly press again.
        let connectionDeadline = Date().addingTimeInterval(25)
        var confirmationPressed = false
        repeat {
            do { try await Task.sleep(nanoseconds: 300_000_000) }
            catch { state(.unknown, "call_observation_cancelled"); return .failed }
            guard !application.isTerminated else { state(.error, "muse_exited_during_call"); return .failed }
            if !confirmationPressed, let confirm = MuseAccessibility.callConfirmation(pid: pid) {
                confirmationPressed = true
                let confirmationResult = AX.press(confirm)
                store.log("native_call_confirmation", String(confirmationResult.rawValue))
            }
            snapshot = MuseAccessibility.snapshot(pid: pid)
            if snapshot.inCall {
                store.log("call_connected_seconds", String(format: "%.3f", Date().timeIntervalSince(started)))
                onState?(.inCall, "call_connected")
                return .connected
            }
            if Task.isCancelled { state(.unknown, "call_observation_cancelled"); return .failed }
        } while Date() < connectionDeadline
        state(.error, "connection_timeout_no_retry")
        return .failed
    }

    public func cleanupIntegrationTestCall(holdSeconds: Double = 2) async -> Bool {
        guard CommandLine.arguments.contains("--integration-test"),
              CommandLine.arguments.contains("--test-call-auto-end") else { return false }
        try? await Task.sleep(nanoseconds: UInt64(max(0, min(holdSeconds, 15)) * 1_000_000_000))
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: Self.museBundleID).first else { return false }
        let snapshot = MuseAccessibility.snapshot(pid: app.processIdentifier)
        guard snapshot.endButtons.count == 1 else { store.log("test_cleanup_missing_end"); return false }
        let result = AX.press(snapshot.endButtons[0])
        try? await Task.sleep(nanoseconds: 700_000_000)
        let after = MuseAccessibility.snapshot(pid: app.processIdentifier)
        let ended = result == .success && !after.busy && after.callButtons.count == 1
        store.log(ended ? "test_call_ended" : "test_call_cleanup_unconfirmed")
        return ended
    }
}
