import AppKit
import AVFoundation
import ServiceManagement
import SwiftUI
struct RootView: View {
    @ObservedObject var model: AppModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 16) {
                    Image(systemName: "waveform.circle.fill").font(.system(size: 58)).foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("HeyMuse Lite").font(.largeTitle.bold())
                        Text(L.text("说 Hey Muse，开始 Muse 通话", "Say Hey Muse to start a Muse call")).foregroundStyle(.secondary)
                    }; Spacer()
                }.padding(.top, 6)
                VStack(alignment: .leading, spacing: 13) {
                    Toggle(L.text("语音唤醒", "Voice wake"), isOn: $model.settings.enabled).font(.title3.weight(.semibold)).toggleStyle(.switch).onChange(of: model.settings.enabled) { model.changed() }
                    Label(model.title, systemImage: model.status == "listening" ? "waveform" : "mic.slash").foregroundStyle(model.status == "listening" ? Color.blue : .secondary)
                    Text(L.text("离线识别 · 不保存、不上传监听音频", "Offline recognition · Listening audio is never saved or uploaded")).font(.caption).foregroundStyle(.secondary)
                    if !model.detail.isEmpty { Text(message(model.detail)).font(.caption).foregroundStyle(.secondary).textSelection(.enabled) }
                }.card()
                VStack(alignment: .leading, spacing: 12) {
                    Label(L.text("唤醒灵敏度", "Wake sensitivity"), systemImage: "slider.horizontal.3").font(.headline)
                    Slider(value: $model.settings.sensitivity, in: 0...1, onEditingChanged: { editing in if !editing { model.changed(restart: true) } })
                    HStack { Text(L.text("更严格", "More selective")); Spacer(); Text(L.text("更灵敏", "More sensitive")) }.font(.caption).foregroundStyle(.secondary)
                }.card()
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(L.text("智能节能", "Smart Battery Saver"), isOn: $model.settings.saverEnabled).onChange(of: model.settings.saverEnabled) { model.changed() }
                    HStack {
                        Stepper(L.text("停止 ≤ \(model.settings.stopThreshold)%", "Stop ≤ \(model.settings.stopThreshold)%"), value: $model.settings.stopThreshold, in: 1...max(1, model.settings.resumeThreshold - 1))
                        Spacer(minLength: 28)
                        Stepper(L.text("恢复 ≥ \(model.settings.resumeThreshold)%", "Resume ≥ \(model.settings.resumeThreshold)%"), value: $model.settings.resumeThreshold, in: min(100, model.settings.stopThreshold + 1)...100)
                    }.disabled(!model.settings.saverEnabled)
                    Toggle(L.text("连接电源后恢复监听", "Resume listening when connected to power"), isOn: $model.settings.restoreOnAC).disabled(!model.settings.saverEnabled)
                    Text(L.text("暂停时释放麦克风和识别模型；两个阈值之间保持此前状态。", "Pausing releases the microphone and model; the prior state is kept between thresholds.")).font(.caption).foregroundStyle(.secondary)
                }.card().onChange(of: model.settings.stopThreshold) { model.changed() }.onChange(of: model.settings.resumeThreshold) { model.changed() }.onChange(of: model.settings.restoreOnAC) { model.changed() }
                VStack(spacing: 14) {
                    Toggle(L.text("开机启动", "Launch at login"), isOn: Binding(get: { model.loginStatus == .enabled }, set: { model.setLogin($0) }))
                    if model.loginStatus == .requiresApproval { Text(L.text("请在系统登录项中允许启动", "Allow HeyMuse Lite in System Login Items")).font(.caption).foregroundStyle(.secondary) }
                    Divider()
                    HStack {
                        Label(L.text("麦克风", "Microphone"), systemImage: "mic"); Spacer()
                        if model.micPermission == .authorized { Text(L.text("已授权", "Allowed")).foregroundStyle(.secondary) }
                        else { Button(L.text("授权…", "Allow…")) { model.microphoneAccess() } }
                    }
                    HStack {
                        Label(L.text("Muse 通话控制", "Muse call control"), systemImage: "hand.point.up.left"); Spacer()
                        if model.accessibility { Text(L.text("已授权", "Allowed")).foregroundStyle(.secondary) }
                        else { Button(L.text("辅助功能授权…", "Allow Accessibility…")) { model.accessibilityAccess() } }
                    }
                }.card()
                Text(L.text("独立监听开发测试版 · 真人唤醒、耗电及其他 Mac 验证尚未完成", "Independent wake development build · Human wake, battery and other-Mac tests pending")).font(.caption).foregroundStyle(.secondary)
            }.padding(28)
        }.background(Color(nsColor: .windowBackgroundColor)).tint(.blue)
    }
    private func message(_ code: String) -> String {
        switch code {
        case "microphone_permission_required": return L.text("请允许麦克风访问，再开启语音唤醒。", "Allow microphone access, then enable voice wake.")
        case "accessibility_required": return L.text("请允许辅助功能，以便启动和检测 Muse 通话。", "Allow Accessibility to start and detect Muse calls.")
        case "paused_for_call": return L.text("Muse 通话期间暂停监听，结束后按设置恢复。", "Listening pauses during Muse calls and resumes according to your settings.")
        case "paused_for_battery": return L.text("已达到节能阈值，音频采集与推理均已停止。", "The battery threshold was reached; capture and inference have stopped.")
        case "muse_state_unknown": return L.text("暂时无法确认 Muse 状态，已暂停监听。", "Muse state cannot be confirmed; listening is paused.")
        case "microphone_release_unverified": return L.text("未能确认麦克风已释放，已停止唤醒；请关闭再开启语音唤醒。", "Microphone release could not be confirmed. Toggle voice wake off and on to retry.")
        case "wake_model_missing", "wake_model_load_failed": return L.text("内置识别模型缺失或加载失败，请从完整安装包重新安装。", "The bundled model is missing or could not be loaded. Reinstall the complete app.")
        case "microphone_format_unavailable", "microphone_conversion_failed", "microphone_start_failed": return L.text("音频输入无法启动，请检查系统输入设备后关闭再开启语音唤醒。", "Audio input could not start. Check the system input device, then toggle voice wake off and on.")
        case "audio_processing_overloaded": return L.text("音频处理跟不上实时输入，监听已停止。请关闭占用较高的程序后重新开启。", "Audio processing fell behind and listening stopped. Reduce system load, then enable it again.")
        case "warming_up_muse": return L.text("正在检测 Muse 页面加载与输入控件状态，就绪后自动请求通话。", "Checking Muse page loading and input readiness before requesting a call.")
        case "launching_muse", "waiting_for_muse_ready": return L.text("正在自动打开 Muse，并等待通话控件就绪。", "Opening Muse automatically and waiting for its call controls.")
        case "muse_ready": return L.text("Muse 已准备好，说 Hey Muse 即可开始通话。", "Muse is ready. Say Hey Muse to start a call.")
        case "muse_exited_retry_ready", "muse_exited_during_call": return L.text("Muse 已退出。监听会按电量设置恢复，下次说 Hey Muse 将自动重新打开。", "Muse exited. Listening resumes according to your power settings; say Hey Muse to reopen it.")
        case "muse_launch_failed", "muse_exited_during_launch": return L.text("Muse 未能启动或在启动时退出；检查安装或登录状态后可再次语音重试。", "Muse could not launch or exited during startup. Check its installation or sign-in, then try the wake phrase again.")
        case "muse_ready_timeout": return L.text("Muse 已打开，但通话控件尚未就绪。请检查登录或弹窗后再次语音重试。", "Muse opened but its call controls are not ready. Check sign-in or dialogs, then try the wake phrase again.")
        case "call_requested": return L.text("已请求 Muse 通话，正在等待接通。", "Muse call requested. Waiting for connection.")
        case "muse_not_installed": return L.text("请先安装 Muse 官方 macOS 应用。", "Install the official Muse macOS app first.")
        case "call_control_unavailable", "call_control_changed", "connection_timeout_no_retry": return L.text("未确认 Muse 通话接通，请检查 Muse。为避免重复呼叫，没有再次按键。", "A Muse call was not confirmed. Check Muse; no repeated call press was sent.")
        default: return code
        }
    }
}
private extension View {
    func card() -> some View {
        padding(18).frame(maxWidth: .infinity, alignment: .leading).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.primary.opacity(0.06)))
    }
}
