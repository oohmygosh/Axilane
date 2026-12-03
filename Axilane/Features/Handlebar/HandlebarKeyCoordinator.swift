// SPDX-License-Identifier: GPL-3.0-or-later
//
// 车把 / 方向盘按键 → CarPlay 控制的装配层。
//
// 链路：HandlebarRemote（MPRemoteCommandCenter 收到 AVRCP 媒体键）
//        → HandlebarGestureEngine（单击 / 双击 / 长按识别）
//        → HandlebarCommand.control（CarPlayControl）
//        → onControl 回调 → NativeReceiver.press() → HID 报告 → 被投屏的 CarPlay。
//
// 只有 CarPlay 会话运行、且用户显式开启「车把/方向盘按键」时才抢占 Now Playing；
// 会话结束立即释放，把媒体键还给音乐 App。

import Foundation

@MainActor
final class HandlebarKeyCoordinator {
    /// 识别出的按键交给上层（主线程）。
    var onControl: ((CarPlayControl) -> Void)?
    var onLog: ((String) -> Void)?

    private let remote = HandlebarRemote()
    private let engine = HandlebarGestureEngine()
    private var tickTimer: Timer?
    private var active = false

    var isActive: Bool { active }

    init() {
        remote.metadata = HandlebarNowPlayingMetadata()
        remote.onLog = { [weak self] in self?.onLog?($0) }
        remote.onEvent = { [weak self] raw, time in
            guard let self else { return }
            let commands = self.engine.handle(raw, atMs: Int64((time * 1000).rounded()))
            self.deliver(commands)
            self.scheduleTick()
        }
        engine.onLog = { [weak self] line in
            self?.onLog?(CWL("车把按键：{1}", [String(describing: line)]))
        }
    }

    /// 开启捕获。失败（例如会话无法激活）时记录原因并保持关闭。
    @discardableResult
    func start() -> Bool {
        guard !active else { return true }
        engine.reset()
        engine.isEnabled = true
        do {
            try remote.enable()
        } catch {
            engine.isEnabled = false
            onLog?(CWL("车把按键捕获开启失败：{1}", [String(describing: error.localizedDescription)]))
            return false
        }
        active = true
        onLog?(CWL("车把按键捕获已开启（媒体键将控制 CarPlay）"))
        return true
    }

    func stop() {
        guard active else { return }
        active = false
        tickTimer?.invalidate(); tickTimer = nil
        engine.reset()
        engine.isEnabled = false
        remote.disable()
        onLog?(CWL("车把按键捕获已关闭（媒体键已还给音乐 App）"))
    }

    /// App 回到前台时尝试抢回按键（其他 App 正在播放时不抢）。
    func reclaimIfPossible() {
        guard active, !remote.isClaimed else { return }
        if remote.reclaim() {
            onLog?(CWL("车把按键已抢回"))
        }
    }

    // MARK: 内部

    private func deliver(_ commands: [HandlebarCommand]) {
        for command in commands {
            onLog?("[按键] 手势映射：\(command.control.title)")
            onControl?(command.control)
        }
    }

    /// 在引擎的下一个截止时间跑一次 tick（延迟单击到期、长按阈值）。
    private func scheduleTick() {
        tickTimer?.invalidate()
        tickTimer = nil
        guard active, let deadline = engine.nextDeadlineMs() else { return }
        let nowMs = HandlebarGestureEngine.nowMs()
        let delay = max(0, Double(deadline - nowMs) / 1000) + 0.001
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            // iOS 16 部署目标：assumeIsolated 需 17+，这里用 Task 跳到主 actor。
            Task { @MainActor [weak self] in
                guard let self, self.active else { return }
                self.deliver(self.engine.tick())
                self.scheduleTick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        tickTimer = timer
    }
}
