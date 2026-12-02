// SPDX-License-Identifier: GPL-3.0-or-later
//
// 通过 MPRemoteCommandCenter 接收蓝牙 AVRCP 车把 / 方向盘媒体键。
//
// 移植并简化自 opencfmoto-ios（AGPL-3.0）的 HandlebarRemote.swift：
//   - iOS 只把 AVRCP 传输键作为 MPRemoteCommand 交给「正在播放（Now Playing）」的
//     App，而该身份需要一个「非 mixable 的 .playback 会话且真的在播放声音」。
//   - 本适配器在捕获开启期间循环播放一段 8 kHz 单声道静音 PCM（音量 0.01），
//     抢占 Now Playing，从而收到 ★/▶/◀ 与长按快进/快退。
//   - 后果：开启捕获会打断正在播放的音乐（Spotify 等暂停）。opencfmoto 的取舍是
//     不自动抢回（等音乐 App 暂停后由上层决定 reclaim）；CarWithin 的「锁屏后台
//     保活」本身也在播静音，因此这里仅在用户明确开启「车把/方向盘按键」且会话运行
//     时才启用，并在会话结束时释放。
//
// App 审核风险（原项目文档，保留）：静音音频循环以维持 Now Playing 是经典拒审点
// （2.5.4「无法播放任何可听内容」）。仅作为用户显式开启的「车把按键捕获」模式随
// 可听语音提示一并说明。
//
// 事件是原始事件（HandlebarRawEvent + 单调时间）；单击/双击/长按识别交给
// HandlebarGestureEngine。

import Foundation
import AVFoundation
import MediaPlayer

/// Now Playing 元数据（ASCII：仪表用自己的字体绘制，◀▶★ 会显示成方框）。
struct HandlebarNowPlayingMetadata {
    var title: String = "CarWithin"
    var artist: String = "< > move  * select"
    var album: String = "CarWithin"
    var durationSeconds: Double = 3600
}

/// 主线程隔离的 AVRCP 媒体键捕获。远程命令的 target 是进程级共享的，务必在释放
/// 对象前调用 `disable()`。
/// 车把捕获是否正占用（非 mixable）音频会话。`CarPlayAudio` 在最后一个流结束后据此
/// 决定不关闭会话。跨线程读，锁保护，故独立于 @MainActor。
enum HandlebarCaptureSession {
    private static let lock = NSLock()
    private static var holding = false
    static var holdsAudioSession: Bool {
        lock.lock(); defer { lock.unlock() }
        return holding
    }
    static func setHolding(_ value: Bool) { lock.lock(); holding = value; lock.unlock() }
}

@MainActor
final class HandlebarRemote {
    private(set) var isEnabled = false
    private(set) var isClaimed = false {
        didSet { HandlebarCaptureSession.setHolding(isEnabled && isClaimed) }
    }

    var metadata = HandlebarNowPlayingMetadata() {
        didSet { if isClaimed { publishNowPlaying() } }
    }

    /// 每个原始事件回调（远程命令处理器通常在主线程）。
    var onEvent: ((HandlebarRawEvent, TimeInterval) -> Void)?
    var onLog: ((String) -> Void)?

    private var player: AVAudioPlayer?
    private var commandTargets: [(MPRemoteCommand, Any)] = []
    private var observers: [NSObjectProtocol] = []

    // MARK: 生命周期

    func enable() throws {
        guard !isEnabled else { return }
        isEnabled = true
        registerCommands()
        startObservers()
        do {
            try claim()
        } catch {
            isEnabled = false
            unregisterCommands()
            stopObservers()
            throw error
        }
    }

    func disable() {
        guard isEnabled else { return }
        isEnabled = false
        HandlebarCaptureSession.setHolding(false)
        unregisterCommands()
        stopObservers()
        player?.stop()
        player = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        if isClaimed {
            CarPlayAudio.endMediaSession()
        }
        isClaimed = false
    }

    /// 重新抢回 Now Playing（App 回到前台、中断结束、音乐暂停后）。其他 App 正在
    /// 播放时不抢（那会暂停骑行者的音乐）。
    @discardableResult
    func reclaim() -> Bool {
        guard isEnabled else { return false }
        if AVAudioSession.sharedInstance().isOtherAudioPlaying { return false }
        do {
            try claim()
            return true
        } catch {
            return false
        }
    }

    // MARK: 会话 / 静音循环

    private struct SilentLoopDidNotStart: LocalizedError {
        var errorDescription: String? { "the silent Now Playing loop did not start" }
    }

    private func claim() throws {
        let session = AVAudioSession.sharedInstance()
        // 非 mixable：抢占 Now Playing 身份。
        try session.setCategory(.playback, mode: .default, options: [])
        try session.setActive(true)
        do {
            if player == nil {
                let p = try AVAudioPlayer(data: Self.silentWAV, fileTypeHint: AVFileType.wav.rawValue)
                p.numberOfLoops = -1
                p.volume = 0.01
                p.prepareToPlay()
                player = p
            }
            guard player?.play() == true else { throw SilentLoopDidNotStart() }
        } catch {
            player?.stop()
            CarPlayAudio.endMediaSession()
            throw error
        }
        isClaimed = true
        publishNowPlaying()
        onLog?("[按键] Now Playing 已激活，音频路由：" + session.currentRoute.outputs.map { $0.portType.rawValue }.joined(separator: ","))
    }

    private func publishNowPlaying() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: metadata.title,
            MPMediaItemPropertyArtist: metadata.artist,
            MPMediaItemPropertyAlbumTitle: metadata.album,
            MPMediaItemPropertyPlaybackDuration: metadata.durationSeconds,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: 0.0,
            MPNowPlayingInfoPropertyPlaybackRate: 1.0,
        ]
    }

    // MARK: 远程命令

    private func registerCommands() {
        let center = MPRemoteCommandCenter.shared()
        func add(_ command: MPRemoteCommand, _ raw: HandlebarRawEvent) {
            command.isEnabled = true
            commandTargets.append((command, command.addTarget(handler: Self.commandHandler(raw: raw, emit: { [weak self] in self?.emit($0) }))))
        }
        add(center.playCommand, .select)
        add(center.pauseCommand, .select)
        add(center.togglePlayPauseCommand, .select)
        add(center.nextTrackCommand, .forward)
        add(center.skipForwardCommand, .forward)
        add(center.previousTrackCommand, .backward)
        add(center.skipBackwardCommand, .backward)
        center.seekForwardCommand.isEnabled = true
        commandTargets.append((center.seekForwardCommand,
                               center.seekForwardCommand.addTarget(handler: Self.seekHandler(began: .forwardHoldBegan, ended: .forwardHoldEnded, emit: { [weak self] in self?.emit($0) }))))
        center.seekBackwardCommand.isEnabled = true
        commandTargets.append((center.seekBackwardCommand,
                               center.seekBackwardCommand.addTarget(handler: Self.seekHandler(began: .backwardHoldBegan, ended: .backwardHoldEnded, emit: { [weak self] in self?.emit($0) }))))
        center.changePlaybackPositionCommand.isEnabled = false
        center.stopCommand.isEnabled = false
    }

    private func unregisterCommands() {
        for (command, target) in commandTargets {
            command.removeTarget(target)
            command.isEnabled = false
        }
        commandTargets.removeAll()
    }

    private nonisolated func emit(_ raw: HandlebarRawEvent) {
        let time = ProcessInfo.processInfo.systemUptime
        Task { @MainActor [weak self] in
            guard let self, self.isEnabled, self.isClaimed else { return }
            self.onLog?("[按键] AVRCP 原始事件：\(raw)")
            self.onEvent?(raw, time)
        }
    }

    private nonisolated static func commandHandler(raw: HandlebarRawEvent,
                                    emit: @escaping (HandlebarRawEvent) -> Void) -> (MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        { _ in emit(raw); return .success }
    }

    private nonisolated static func seekHandler(began: HandlebarRawEvent, ended: HandlebarRawEvent,
                                    emit: @escaping (HandlebarRawEvent) -> Void) -> (MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        return { event in
            guard let seek = event as? MPSeekCommandEvent else { return .commandFailed }
            switch seek.type {
            case .beginSeeking: emit(began)
            case .endSeeking: emit(ended)
            @unknown default: return .commandFailed
            }
            return .success
        }
    }

    // MARK: 音频会话通知

    private func startObservers() {
        let nc = NotificationCenter.default
        let session = AVAudioSession.sharedInstance()
        observers.append(nc.addObserver(forName: AVAudioSession.interruptionNotification, object: session,
                                        queue: .main) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard let self, self.isEnabled, let raw,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            switch type {
            case .began: self.isClaimed = false; self.onLog?("[按键] 音频中断，媒体键捕获已让位")
            case .ended: self.reclaim()
            @unknown default: break
            }
        })
        observers.append(nc.addObserver(forName: AVAudioSession.silenceSecondaryAudioHintNotification, object: session,
                                        queue: .main) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionSilenceSecondaryAudioHintTypeKey] as? UInt
            guard let self, self.isEnabled, !self.isClaimed, let raw,
                  let type = AVAudioSession.SilenceSecondaryAudioHintType(rawValue: raw), type == .end else { return }
            self.reclaim()
        })
        observers.append(nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: session,
                                        queue: .main) { [weak self] _ in
            guard let self, self.isEnabled, self.isClaimed, let p = self.player, !p.isPlaying else { return }
            p.play()
        })
        observers.append(nc.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: session,
                                        queue: .main) { [weak self] _ in
            guard let self, self.isEnabled else { return }
            self.player = nil
            self.isClaimed = false
            self.unregisterCommands()
            self.registerCommands()
            self.reclaim()
        })
    }

    private func stopObservers() {
        for o in observers { NotificationCenter.default.removeObserver(o) }
        observers.removeAll()
    }

    // MARK: 静音 WAV

    /// 1 秒 8 kHz 单声道 16 位 PCM 静音（RIFF/WAVE）。
    static let silentWAV: Data = {
        let rate: UInt32 = 8_000, samples = rate
        let dataBytes = samples * 2
        var wav = Data()
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { wav.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { wav.append(contentsOf: $0) } }
        wav.append(contentsOf: Array("RIFF".utf8)); u32(36 + dataBytes); wav.append(contentsOf: Array("WAVE".utf8))
        wav.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1); u32(rate); u32(rate * 2); u16(2); u16(16)
        wav.append(contentsOf: Array("data".utf8)); u32(dataBytes)
        wav.append(Data(count: Int(dataBytes)))
        return wav
    }()
}
