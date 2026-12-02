// SPDX-License-Identifier: GPL-3.0-or-later
//
// 蓝牙车把 / 方向盘媒体键（AVRCP）→ CarPlay 界面控制。
//
// 移植并简化自 opencfmoto-ios（AGPL-3.0）的
//   HandlebarGestureEngine.swift（tap / double / hold 状态机）
//   HandlebarPresets.swift        （按键映射）
//   DashInput.swift               （抽象按键）
// 目标：把 iOS 通过 MPRemoteCommandCenter 收到的播放/暂停/上一曲/下一曲/长按
// 快进快退，识别为单击/双击/长按手势，再映射成 CarWithin 现有的 CarPlayControl，
// 走 NativeReceiver.press() → HID 报告的既有链路控制被投屏的 CarPlay。
//
// 与 opencfmoto 的区别：
//   - 不依赖 OpenCfMotoKit 的 MonotonicClock / Log / ByteWriter，全部自包含。
//   - 去掉 presence 探测与音量 ▲/▼ 路径（CarWithin 不抢音量键）。
//   - 动作直接映射到 CarPlayControl，而非它的 DashInput。
//   - 默认「延迟单击」：只要某个键的双击动作 ≠ 单击动作，单击就等双击窗口
//     （300 ms）结束再发，避免「▶▶=主页」先误发一次「下一项」。

import Foundation

/// 蓝牙 AVRCP 媒体键的原始事件（在 iOS 上可观测到的子集）。
enum HandlebarRawEvent: String, CaseIterable {
    /// ★ / 播放暂停：play / pause / togglePlayPause。
    case select
    /// ▶ / 下一曲：nextTrack / skipForward。
    case forward
    /// ◀ / 上一曲：previousTrack / skipBackward。
    case backward
    /// ▶ 长按：AVRCP FAST_FORWARD 的 seek begin / end。
    case forwardHoldBegan, forwardHoldEnded
    /// ◀ 长按：AVRCP REWIND 的 seek begin / end。
    case backwardHoldBegan, backwardHoldEnded
}

/// 一个已识别的手势（每键三个通道：单击 / 双击 / 长按）。
enum HandlebarGesture: String, CaseIterable {
    case selectPress, selectDouble, selectLong
    case forwardPress, forwardDouble, forwardLong
    case backwardPress, backwardDouble, backwardLong
}

/// 手势 → CarPlayControl 的可配置映射。
struct HandlebarMap {
    var selectPress: CarPlayControl = .select
    var selectDouble: CarPlayControl = .home
    var selectLong: CarPlayControl = .siri
    var forwardPress: CarPlayControl = .knobNext
    var forwardDouble: CarPlayControl = .home
    var forwardLong: CarPlayControl = .siri
    var backwardPress: CarPlayControl = .knobPrevious
    var backwardDouble: CarPlayControl = .back
    var backwardLong: CarPlayControl = .siri

    func control(for gesture: HandlebarGesture) -> CarPlayControl {
        switch gesture {
        case .selectPress: return selectPress
        case .selectDouble: return selectDouble
        case .selectLong: return selectLong
        case .forwardPress: return forwardPress
        case .forwardDouble: return forwardDouble
        case .forwardLong: return forwardLong
        case .backwardPress: return backwardPress
        case .backwardDouble: return backwardDouble
        case .backwardLong: return backwardLong
        }
    }
}

/// 一次识别结果：手势 + 目标控制。
struct HandlebarCommand {
    let gesture: HandlebarGesture
    let control: CarPlayControl
    let timeMs: Int64
}

/// 线程安全（NSLock）的手势识别状态机，纯时钟驱动，无定时器线程。
/// 调用方在收到原始事件后调用 `handle(_:atMs:)`，并按 `nextDeadlineMs()` 安排
/// `tick(atMs:)`（或周期性地 ~100 ms 调一次）。
final class HandlebarGestureEngine {
    /// 双击窗口与长按阈值。
    static let doubleTapMs: Int64 = 300
    static let holdMs: Int64 = 600

    enum Channel: CaseIterable {
        case select, forward, backward

        var single: HandlebarGesture {
            switch self {
            case .select: return .selectPress
            case .forward: return .forwardPress
            case .backward: return .backwardPress
            }
        }
        var double: HandlebarGesture {
            switch self {
            case .select: return .selectDouble
            case .forward: return .forwardDouble
            case .backward: return .backwardDouble
            }
        }
        var long: HandlebarGesture {
            switch self {
            case .select: return .selectLong
            case .forward: return .forwardLong
            case .backward: return .backwardLong
            }
        }
    }

    private struct Tap {
        var lastAt: Int64 = 0
        var pendingDeadline: Int64?
        var pendingFiresSingle = false
    }
    private struct Held {
        var downAt: Int64?
        var firedLong = false
    }

    private let lock = NSLock()
    private var map: HandlebarMap
    private var enabled: Bool
    private var taps: [HandlebarGesture: Tap] = [:]
    private var held: [Channel: Held] = [:]
    private var logLines: [String] = []
    /// 引擎识别到手势时回调（锁外调用，可安全跳到主线程）。
    var onLog: ((String) -> Void)?

    init(map: HandlebarMap = HandlebarMap(), enabled: Bool = true) {
        self.map = map
        self.enabled = enabled
    }

    var isEnabled: Bool {
        get { lock.lock(); defer { lock.unlock() }; return enabled }
        set {
            lock.lock()
            enabled = newValue
            if !newValue { cancelAllLocked() }
            lock.unlock()
        }
    }

    func updateMap(_ map: HandlebarMap) {
        lock.lock(); self.map = map; lock.unlock()
    }

    /// 取消所有待决单击 / 长按（会话结束、关闭捕获）。
    func reset() {
        lock.lock(); cancelAllLocked(); lock.unlock()
    }

    // MARK: 原始事件

    @discardableResult
    func handle(_ event: HandlebarRawEvent) -> [HandlebarCommand] {
        handle(event, atMs: Self.nowMs())
    }

    @discardableResult
    func handle(_ event: HandlebarRawEvent, atMs now: Int64) -> [HandlebarCommand] {
        switch event {
        case .select: return tap(.select, atMs: now)
        case .forward: return tap(.forward, atMs: now)
        case .backward: return tap(.backward, atMs: now)
        case .forwardHoldBegan: return press(.forward, atMs: now)
        case .forwardHoldEnded: return release(.forward, atMs: now)
        case .backwardHoldBegan: return press(.backward, atMs: now)
        case .backwardHoldEnded: return release(.backward, atMs: now)
        }
    }

    @discardableResult
    func tick(atMs now: Int64) -> [HandlebarCommand] {
        lock.lock()
        var out = fireDueTimersLocked(now: now)
        out += holdsAtThresholdLocked(now: now)
        let lines = logLines; logLines.removeAll()
        lock.unlock()
        for l in lines { onLog?(l) }
        return out
    }

    @discardableResult
    func tick() -> [HandlebarCommand] { tick(atMs: Self.nowMs()) }

    /// 下一次 `tick` 有事可做的最早时间（ms），无事返回 nil。
    func nextDeadlineMs() -> Int64? {
        lock.lock(); defer { lock.unlock() }
        var candidates: [Int64] = []
        for (_, t) in taps where t.pendingFiresSingle {
            if let d = t.pendingDeadline { candidates.append(d) }
        }
        if enabled {
            for (_, h) in held {
                if let down = h.downAt { candidates.append(down + Self.holdMs) }
            }
        }
        return candidates.min()
    }

    // MARK: 底层输入

    private func tap(_ channel: Channel, atMs now: Int64) -> [HandlebarCommand] {
        perform(now) { out in
            guard enabled else { return }
            var t = taps[channel.single] ?? Tap()
            let gap = now - t.lastAt
            t.lastAt = now
            let window = Self.doubleTapMs
            // 第二次按下落在窗口内（gap ≥ 1 ms）→ 双击：取消待决单击，只发双击。
            if t.pendingDeadline != nil, gap >= 1 && gap < window {
                t.pendingDeadline = nil
                taps[channel.single] = t
                out.append(command(channel.double, atMs: now))
                return
            }
            t.pendingDeadline = now + window
            t.pendingFiresSingle = true
            taps[channel.single] = t
            // 延迟单击：等窗口结束（在 tick 里发），避免双击误发一次单击。
        }
    }

    private func press(_ channel: Channel, atMs now: Int64) -> [HandlebarCommand] {
        perform(now) { _ in
            guard enabled else { return }
            var h = held[channel] ?? Held()
            if h.downAt != nil || h.firedLong { return }
            h.downAt = now
            held[channel] = h
        }
    }

    private func release(_ channel: Channel, atMs now: Int64) -> [HandlebarCommand] {
        perform(now) { out in
            guard enabled else { return }
            var h = held[channel] ?? Held()
            if h.firedLong { held[channel] = Held(); return }
            guard let down = h.downAt else { return }
            h.downAt = nil
            held[channel] = h
            let heldMs = now - down
            if heldMs >= Self.holdMs {
                taps[channel.single]?.pendingDeadline = nil
                out.append(command(channel.long, atMs: now))
            } else {
                // 短按（长按阈值内松开）按单击处理。
                var t = taps[channel.single] ?? Tap()
                let gap = now - t.lastAt
                t.lastAt = now
                let window = Self.doubleTapMs
                if t.pendingDeadline != nil, gap >= 1 && gap < window {
                    t.pendingDeadline = nil
                    taps[channel.single] = t
                    out.append(command(channel.double, atMs: now))
                } else {
                    t.pendingDeadline = now + window
                    t.pendingFiresSingle = true
                    taps[channel.single] = t
                }
            }
        }
    }

    // MARK: 核心（持锁）

    private func perform(_ now: Int64, _ body: (inout [HandlebarCommand]) -> Void) -> [HandlebarCommand] {
        lock.lock()
        var out = fireDueTimersLocked(now: now)
        body(&out)
        let lines = logLines; logLines.removeAll()
        lock.unlock()
        for l in lines { onLog?(l) }
        return out
    }

    private func command(_ gesture: HandlebarGesture, atMs now: Int64) -> HandlebarCommand {
        let control = map.control(for: gesture)
        logLines.append("\(gesture.rawValue) → \(control.rawValue)")
        return HandlebarCommand(gesture: gesture, control: control, timeMs: now)
    }

    private func fireDueTimersLocked(now: Int64) -> [HandlebarCommand] {
        var due: [(Int64, HandlebarGesture)] = []
        for (g, t) in taps {
            guard let d = t.pendingDeadline, d <= now else { continue }
            taps[g]?.pendingDeadline = nil
            if t.pendingFiresSingle { due.append((d, g)) }
        }
        var out: [HandlebarCommand] = []
        for (d, g) in due.sorted(by: { $0.0 < $1.0 }) {
            out.append(command(g, atMs: d))
        }
        return out
    }

    private func holdsAtThresholdLocked(now: Int64) -> [HandlebarCommand] {
        guard enabled else { return [] }
        var out: [HandlebarCommand] = []
        for ch in Channel.allCases {
            guard var h = held[ch], let down = h.downAt, now - down >= Self.holdMs, !h.firedLong else { continue }
            h.firedLong = true
            h.downAt = nil
            held[ch] = h
            taps[ch.single]?.pendingDeadline = nil
            out.append(command(ch.long, atMs: down + Self.holdMs))
        }
        return out
    }

    private func cancelAllLocked() {
        taps.removeAll()
        held.removeAll()
    }

    static func nowMs() -> Int64 { Int64((ProcessInfo.processInfo.systemUptime * 1000).rounded()) }
}
