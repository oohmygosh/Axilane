import CoreBluetooth
import Foundation
import UIKit

/// Read-only multibrand telemetry. Confined to the BMS worker queue.
/// Existing ANT preference keys and the callback model remain compatible with older builds.
final class ANTBMSWorker: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    let queue: DispatchQueue
    private var foreground: Bool
    private var rawTraceCount = 0
    private var nextRawTrace = 0.0
    private var rawTraceUntil = 0.0
    struct Device {
        let id: UUID
        let name: String
        let rssi: Int
        let family: BMSFamily?
    }
    private struct Selection { let id: UUID; let name: String; let family: BMSFamily }
    private var pendingSelection: Selection?
    private var lastReadingUptime: TimeInterval?
    private(set) var phase: BMSConnectionPhase = .idle
    var isConfirmingSelection: Bool { pendingSelection != nil }
    var isScanning: Bool { central?.isScanning == true }
    var isManualRetryBlocked: Bool { selectedFamily == .huangjin && [.connecting, .discovering, .subscribing, .waitingForData].contains(phase) } // Other families preserve original retry controls.
    var savedID: UUID? { defaults.string(forKey: "antBMSPeripheral").flatMap(UUID.init(uuidString:)) }
    var savedName: String { defaults.string(forKey: "antBMSName") ?? "未选择" }
    var savedFamily: BMSFamily? { savedID.flatMap { rememberedFamily(for: $0) } }
    private struct Link { let writer: CBCharacteristic; let reader: CBCharacteristic; let priority: Int }
    private let defaults: UserDefaults
    private var central: CBCentralManager?
    private var peripheral: CBPeripheral?
    private var discovered: [UUID: CBPeripheral] = [:]
    private var found = BMSScanResults()
    private static let supportedServices = Set(BMSFamily.allCases.flatMap { $0.channels.map { BMSFamily.normalizedUUID($0.service) } })
    private var links: [Link] = []
    private var linkIndex = -1
    private var writer: CBCharacteristic?
    private var reader: CBCharacteristic?
    // The observed successful iOS session enabled the second UART's notify channel first.
    // It is a compatibility candidate, not a confirmed shared CCCD mechanism.
    private static let hjAuxService = CBUUID(string: "00400001-B5A3-F393-E0A9-E50E24DCCA9E")
    private static let hjAuxNotify = CBUUID(string: "00400003-B5A3-F393-E0A9-E50E24DCCA9E")
    private var hjAuxReader: CBCharacteristic?
    private var hjAuxStage = 0
    private var hjAllowData = false
    private var hjDiscoveryQueue: [CBService] = []
    private var parser = BMSReadOnlyProtocol(family: .ant)
    private var timer: DispatchSourceTimer?
    private var reconnectWork: DispatchWorkItem?
    private var reconnectGeneration = UUID()
    private var scanTimeout: DispatchWorkItem?
    private var scanGeneration = UUID()
    private var enabled = false
    private var automaticReconnect = true
    private var scanRequested = false
    private var writePending = false
    private var sendQueue: [Data] = []
    private var queuedAt = 0.0
    private var connectedAt: TimeInterval?
    private var channelAt: TimeInterval?
    private var lastValidAt: TimeInterval?
    private var retryDelay: TimeInterval = 2
    private var lastTickRefresh = -Double.infinity
    private var disconnecting = Set<UUID>()
    private var disconnectStartedAt: [UUID: TimeInterval] = [:]
    /// Only callbacks for the service objects requested in this discovery pass count.
    private var pendingServices = Set<ObjectIdentifier>()
    private var access: BMSAccessStore.Access?
    private(set) var status = "未连接 BMS"
    private(set) var sample: ANTBMSSample?
    var onChange: (() -> Void)?
    var onLog: ((String) -> Void)?
    var devices: [Device] {
        found.devices.map { device in
            Device(id: device.id, name: device.name ?? "未命名设备", rssi: found.signalStrength[device.id] ?? 127,
                family: device.id == pendingSelection?.id ? pendingSelection?.family :
                    BMSSelectionPolicy.family(saved: defaults.string(forKey: "bmsFamily." + device.id.uuidString), inferred: device.family))
        }
    }
    var selectedID: UUID? { pendingSelection?.id ?? savedID }
    var selectedName: String { pendingSelection?.name ?? savedName }
    func rememberedFamily(for id: UUID) -> BMSFamily? {
        if let raw = defaults.string(forKey: "bmsFamily." + id.uuidString) { return BMSFamily(rawValue: raw) }
        return savedID == id ? .ant : nil // Legacy ANT selections had no family field.
    }
    var presentation: BMSConnectionPresentation {
        BMSConnectionPresentation(enabled: enabled, hasSelection: selectedID != nil, family: selectedFamily,
            phase: phase, hasFreshData: freshReading != nil,
            lastReadingAge: lastReadingUptime.map { ProcessInfo.processInfo.systemUptime - $0 }, reason: status)
    }
    var selectedFamily: BMSFamily { pendingSelection?.family ?? savedFamily ?? .ant }
    private func remember(_ selection: Selection) {
        defaults.set(selection.id.uuidString, forKey: "bmsRememberedID." + selection.family.rawValue)
        defaults.set(selection.name, forKey: "bmsRememberedName." + selection.family.rawValue)
    }
    var freshReading: ANTBMSReading? {
        guard let sample, sample.isFresh(at: ProcessInfo.processInfo.systemUptime) else { return nil }
        return sample.reading
    }
    init(defaults: UserDefaults, queue: DispatchQueue, foreground: Bool) {
        self.defaults = defaults
        self.queue = queue
        self.foreground = foreground
        // Move the former isolated YY entry into the unified client once; preserve ANT choices.
        if !defaults.bool(forKey: "bmsUnifiedYYMigration") {
            if let raw = defaults.string(forKey: "experimentalYYBMSPeripheral"), let id = UUID(uuidString: raw) {
                let familyKey = "bmsFamily." + id.uuidString
                let activeANT = defaults.bool(forKey: "antBMSEnabled") && defaults.string(forKey: "antBMSPeripheral") == raw
                if defaults.string(forKey: familyKey) == nil, !activeANT {
                    defaults.set(BMSFamily.yanyang.rawValue, forKey: familyKey)
                }
                if defaults.bool(forKey: "experimentalYYBMSEnabled"), !defaults.bool(forKey: "antBMSEnabled") {
                    defaults.set(raw, forKey: "antBMSPeripheral")
                    defaults.set(defaults.string(forKey: "experimentalYYBMSName") ?? "彦阳保护板", forKey: "antBMSName")
                    defaults.set(true, forKey: "antBMSEnabled")
                }
            }
            defaults.set(false, forKey: "experimentalYYBMSEnabled")
            defaults.set(true, forKey: "bmsUnifiedYYMigration")
        }
        // Remove unsupported saved selection before starting any BLE activity.
        if let raw = defaults.string(forKey: "antBMSPeripheral"),
           (defaults.string(forKey: "bmsFamily." + raw).map { BMSFamily(rawValue: $0) == nil } == true) {
            defaults.removeObject(forKey: "antBMSPeripheral")
            defaults.removeObject(forKey: "antBMSName")
        }
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("bmsFamily.") {
            if let raw = defaults.string(forKey: key), BMSFamily(rawValue: raw) == nil { defaults.removeObject(forKey: key) }
        }
        defaults.removeObject(forKey: "bmsPreferredFamily")
        super.init()
        clearUnsupportedSelection()
    }
    @discardableResult
    private func clearUnsupportedSelection() -> Bool {
        guard let id = selectedID,
              let raw = defaults.string(forKey: "bmsFamily." + id.uuidString),
              BMSFamily(rawValue: raw) == nil else { return false }
        defaults.removeObject(forKey: "antBMSPeripheral")
        defaults.removeObject(forKey: "antBMSName")
        sample = nil
        update("原板型已不再支持，请重新选择设备与板型", phase: .needsFamily)
        return true
    }
    deinit { timer?.cancel(); reconnectWork?.cancel(); scanTimeout?.cancel() }
    func setForeground(_ value: Bool) {
        foreground = value
        guard value else { return }
        resumeForegroundScan()
    }
    private func resumeForegroundScan() {
        guard enabled, peripheral == nil else { return }
        if scanRequested || central?.isScanning == true { central?.stopScan(); beginScan() }
        else if automaticReconnect { connectRememberedOrScan() }
    }
    func start() {
        guard !enabled else { return }
        enabled = true
        onLog?("独立 BMS 蓝牙队列已启动（扫描、协议解析、读取定时器）")
        automaticReconnect = true
        if central == nil { update("等待蓝牙可用", phase: .bluetoothUnavailable); central = CBCentralManager(delegate:self,queue:queue) }
        else if central?.state == .poweredOn { connectRememberedOrScan() }
        else { update("等待蓝牙可用", phase: .bluetoothUnavailable) }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + .milliseconds(250), repeating: .milliseconds(250), leeway: .milliseconds(25))
        timer.setEventHandler { [weak self] in self?.tick() }
        self.timer = timer; timer.resume()
    }
    func stop() {
        enabled=false;scanRequested=false;scanGeneration=UUID();timer?.cancel();timer=nil
        reconnectWork?.cancel();reconnectWork=nil;scanTimeout?.cancel();scanTimeout=nil
        central?.stopScan();pendingSelection=nil;lastReadingUptime=nil;clearConnection();update("未连接 BMS", phase: .idle)
    }
    func scan() {
        guard enabled else { return }
        scanRequested=true;found = BMSScanResults();discovered.removeAll();beginScan()
    }
    @discardableResult
    func select(_ id:UUID, family: BMSFamily? = nil, requiresConfirmation: Bool = false) -> Bool {
        guard enabled,let device=found[id],let family=family ?? rememberedFamily(for: id) ?? device.family else { return false }
        automaticReconnect = true
        sample=nil;lastReadingUptime=nil
        let selection = Selection(id: id, name: device.name ?? "未命名设备", family: family)
        if requiresConfirmation { pendingSelection = selection }
        else { pendingSelection = nil; persist(selection) }
        reconnectWork?.cancel();reconnectWork=nil;scanTimeout?.cancel();scanTimeout=nil
        central?.stopScan();scanRequested=false;clearConnection();retryDelay=2
        connectRememberedOrScan()
        return true
    }
    private func persist(_ selection: Selection) {
        remember(selection)
        
        defaults.set(selection.id.uuidString, forKey: "antBMSPeripheral")
        defaults.set(selection.name, forKey: "antBMSName")
        defaults.set(selection.family.rawValue, forKey: "bmsFamily." + selection.id.uuidString)
    }
    @discardableResult
    func confirmSelection() -> Bool {
        guard let pendingSelection, freshReading != nil else { return false }
        persist(pendingSelection); self.pendingSelection = nil; onChange?(); return true
    }
    func cancelSelection() {
        guard pendingSelection != nil else { return }
        pendingSelection=nil;lastReadingUptime=nil
        reconnectWork?.cancel();reconnectWork=nil;scanTimeout?.cancel();central?.stopScan();clearConnection()
        automaticReconnect=true
        if enabled { connectRememberedOrScan() }
        else { update("已取消添加电池", phase: .idle) }
    }
    func retry() {
        guard enabled else { start(); return }
        // A user tap must not tear down the connection while the subscribed channel is starting.
        guard !isManualRetryBlocked else { return }
        automaticReconnect=true;retryDelay=2
        reconnectWork?.cancel();reconnectWork=nil;scanTimeout?.cancel();central?.stopScan();clearConnection()
        connectRememberedOrScan()
    }
    func cancelConnection() {
        automaticReconnect=false;scanRequested=false
        reconnectWork?.cancel();reconnectWork=nil;scanTimeout?.cancel();central?.stopScan();clearConnection()
        update("连接已暂停，可手动重试", phase: .idle)
    }
    func setFamily(_ family:BMSFamily) {
        guard let id=selectedID else { return }
        automaticReconnect = true
        if let pendingSelection { self.pendingSelection = Selection(id: id, name: pendingSelection.name, family: family) }
        else {
            let previous = selectedFamily
            if previous != family, defaults.string(forKey:"bmsRememberedID."+previous.rawValue) == id.uuidString {
                defaults.removeObject(forKey:"bmsRememberedID."+previous.rawValue)
                defaults.removeObject(forKey:"bmsRememberedName."+previous.rawValue)
            }
            persist(Selection(id:id,name:savedName,family:family))
        }
        lastReadingUptime=nil
        reconnectWork?.cancel();reconnectWork=nil;scanTimeout?.cancel();scanTimeout=nil;central?.stopScan();clearConnection()
        if enabled { connectRememberedOrScan() } else { update(family.supportDescription) }
    }
    func saveAccess(password:String,mac:String) throws {
        guard let id=selectedID else { return }
        let password=password.trimmingCharacters(in:.whitespacesAndNewlines)
        let mac=mac.trimmingCharacters(in:.whitespacesAndNewlines)
        if !password.isEmpty {
            let valid = selectedFamily == .jbd
                ? password.utf8.count==6 && password.utf8.allSatisfy { (32...126).contains($0) }
                : password.range(of:"^[0-9]{6}$|^[0-9A-Fa-f]{12}$",options:.regularExpression) != nil
            guard valid else { throw AccessError.invalidPassword }
        }
        guard mac.isEmpty || mac.range(of:"^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$",options:.regularExpression) != nil else { throw AccessError.invalidMAC }
        try BMSAccessStore.save(.init(password:password,mac:mac),id:id)
        setFamily(selectedFamily)
    }
    enum AccessError: LocalizedError {
        case invalidPassword, invalidMAC
        var errorDescription:String? {
            self == .invalidMAC ? "请输入真实的六字节 MAC，例如 AA:BB:CC:DD:EE:FF；不清楚可留空。" : "JBD 密码需六位可打印字符；蓝宝匹配码需六位数字或十二位十六进制。"
        }
    }
    func forget() {
        let id=savedID, family=savedFamily ?? selectedFamily
        automaticReconnect=true
        if defaults.string(forKey:"bmsRememberedID."+family.rawValue) == id?.uuidString {
            defaults.removeObject(forKey:"bmsRememberedID."+family.rawValue)
            defaults.removeObject(forKey:"bmsRememberedName."+family.rawValue)
        }
        pendingSelection=nil;lastReadingUptime=nil
        central?.stopScan();scanTimeout?.cancel();clearConnection();reconnectWork?.cancel();reconnectWork=nil
        if let id { BMSAccessStore.remove(id);defaults.removeObject(forKey:"bmsFamily."+id.uuidString) }
        defaults.removeObject(forKey:"antBMSPeripheral");defaults.removeObject(forKey:"antBMSName")
        if enabled { scan() } else { update("未选择 BMS") }
    }
    func restoreSelection(id:UUID?,name:String?,family:String? = nil) {
        automaticReconnect = true; scanRequested=false; scanGeneration=UUID(); reconnectGeneration=UUID()
        pendingSelection=nil;lastReadingUptime=nil
        clearConnection();reconnectWork?.cancel();reconnectWork=nil
        central?.stopScan();scanTimeout?.cancel()
        if let id {
            defaults.set(id.uuidString,forKey:"antBMSPeripheral");defaults.set(name ?? "BMS",forKey:"antBMSName")
            if let family { defaults.set(family,forKey:"bmsFamily."+id.uuidString) }
        } else { defaults.removeObject(forKey:"antBMSPeripheral");defaults.removeObject(forKey:"antBMSName") }
        if clearUnsupportedSelection() { return }
        if enabled { connectRememberedOrScan() } else { update("已恢复车辆 BMS 配置") }
    }
    func centralManagerDidUpdateState(_ central:CBCentralManager) {
        guard enabled else { return }
        if central.state == .poweredOn {
            if scanRequested {beginScan()}else{connectRememberedOrScan()}
        } else {
            reconnectWork?.cancel();reconnectWork=nil;scanTimeout?.cancel();scanTimeout=nil
            clearConnection();disconnecting.removeAll();disconnectStartedAt.removeAll()
            switch central.state {
            case .unauthorized:update("蓝牙权限未允许，请在系统设置中开启", phase: .bluetoothUnavailable)
            case .poweredOff:update("蓝牙已关闭，请在系统设置中开启", phase: .bluetoothUnavailable)
            case .unsupported:update("此设备不支持 BMS 蓝牙读取", phase: .bluetoothUnavailable)
            default:update("等待蓝牙可用", phase: .bluetoothUnavailable)
            }
        }
    }
    private func connectRememberedOrScan() {
        guard enabled,automaticReconnect,let central,central.state == .poweredOn,peripheral==nil else{return}
        guard let id=selectedID else{scan();return}
        let family=selectedFamily
        if !family.supportsGATT {
            parser=BMSReadOnlyProtocol(family:family)
            scanRequested=true;beginScan()
            return
        }
        if disconnecting.contains(id) {
            if central.retrievePeripherals(withIdentifiers:[id]).first?.state == .disconnected {
                disconnecting.remove(id); disconnectStartedAt.removeValue(forKey:id)
            } else if let started = disconnectStartedAt[id], ProcessInfo.processInfo.systemUptime - started >= 12 {
                automaticReconnect = false
                update("旧蓝牙连接超过 12 秒未释放，请关闭其他保护板 App 或重新开启蓝牙后手动重试", phase: .idle)
                return
            }
        }
        guard !disconnecting.contains(id) else{update("正在等待旧蓝牙连接断开…", phase: .reconnecting);scheduleReconnect();return}
        if family != .huangjin {
            do {access=try BMSAccessStore.load(id)} catch {update(error.localizedDescription, phase: .needsAccess);return}
        } else { access=nil }
        let cached = discovered[id] ?? central.retrievePeripherals(withIdentifiers:[id]).first
        if let target = cached {
            central.stopScan();scanTimeout?.cancel();scanTimeout=nil;scanRequested=false;peripheral=target;target.delegate=self
            parser=BMSReadOnlyProtocol(family:family,password:access?.password,mac:access?.mac)
            connectedAt=ProcessInfo.processInfo.systemUptime
            update("正在连接 \(selectedName)（\(family.shortName)）…", phase: .connecting)
            if target.state == .connected { centralManager(central, didConnect: target) }
            else { central.connect(target) }
        } else {scanRequested=true;beginScan()}
    }
    private func beginScan() {
        guard enabled,let central,central.state == .poweredOn else{return}
        scanTimeout?.cancel(); scanGeneration = UUID(); let generation = scanGeneration
        let services = Self.supportedServices.map(CBUUID.init(string:))
        central.scanForPeripherals(withServices:foreground || selectedFamily == .xiaoha ? nil:services,
            options:[CBCentralManagerScanOptionAllowDuplicatesKey:true])
        if peripheral == nil { update(selectedFamily == .xiaoha && selectedID != nil ? "正在监听小哈广播电量…":"正在扫描 BMS 与电量计…", phase: .scanning) } else { onChange?() }
        // A selected broadcast-only battery needs continuous listening, not GATT reconnect backoff.
        // iOS may still suppress duplicate/name advertisements while the app is in the background.
        if selectedFamily == .xiaoha, selectedID != nil { return }
        let timeout=DispatchWorkItem { [weak self] in
            guard let self,self.enabled,self.scanGeneration == generation,self.central?.isScanning == true else{return}
            self.central?.stopScan();self.scanRequested=false;self.scanTimeout=nil
            if self.peripheral==nil {
                self.update(self.found.devices.isEmpty ? "未找到 BMS，请确认蓝牙模块已开启":"请选择自己的设备与板型", phase: self.selectedID == nil ? .idle : .reconnecting)
                if self.selectedID != nil { self.scheduleReconnect() }
            } else { self.onChange?() }
        }
        scanTimeout=timeout;queue.asyncAfter(deadline:.now()+15,execute:timeout)
    }
    func centralManager(_ central:CBCentralManager,didDiscover item:CBPeripheral,advertisementData:[String:Any],rssi RSSI:NSNumber) {
        guard enabled else{return}
        let advertisedName = (advertisementData[CBAdvertisementDataLocalNameKey] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let name = advertisedName ?? found[item.identifier]?.name ?? item.name ?? ""
        let services=((advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? [])+(advertisementData[CBAdvertisementDataOverflowServiceUUIDsKey] as? [CBUUID] ?? [])).map(\.uuidString)
        let manufacturer=advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data
        let company=manufacturer.flatMap { data -> UInt16? in guard data.count>=2 else{return nil};let b=[UInt8](data);return UInt16(b[0])|UInt16(b[1])<<8 }
        let family=BMSFamily.identify(name:name,services:services,manufacturerID:company,manufacturerData:manufacturer)
        // Upstream's supported BMS advertisements and known serial-service candidates only.
        let relevant = family != nil || item.identifier == selectedID || services.contains { Self.supportedServices.contains(BMSFamily.normalizedUUID($0)) }
        guard relevant,!name.uppercased().hasPrefix("CJ01"),found[item.identifier] != nil || item.identifier==selectedID || found.count<100 else{return}
        discovered[item.identifier]=item
        found.record(id: item.identifier, name: name, family: family, rssi: RSSI.intValue)
        let now=ProcessInfo.processInfo.systemUptime
        if let broadcast=BMSXiaohaAdvertisement.sample(name:advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? "", deviceID:item.identifier,
            selectedID:selectedID, family:selectedFamily, acceptingUpdates:automaticReconnect, uptime:now) {
            sample=broadcast;lastReadingUptime=now;retryDelay=2
            update("小哈广播电量已更新；仅提供电量", phase: .receiving)
        } else {
            onChange?()
            if automaticReconnect,selectedID==item.identifier,peripheral==nil,selectedFamily.supportsGATT {connectRememberedOrScan()}
        }
    }
    func centralManager(_ central:CBCentralManager,didConnect item:CBPeripheral) {
        guard enabled,central === self.central,item === peripheral,item.state == .connected,phase == .connecting else{return}
        connectedAt=ProcessInfo.processInfo.systemUptime
        update("已连接蓝牙，正在发现 \(selectedFamily.shortName) 通道…", phase: .discovering)
        item.discoverServices(nil)
    }
    func centralManager(_ central:CBCentralManager,didFailToConnect item:CBPeripheral,error:Error?) {
        guard central === self.central else { return }
        disconnected(item,"BMS 连接失败" + (error.map { "：" + $0.localizedDescription } ?? ""))
    }
    func centralManager(_ central:CBCentralManager,didDisconnectPeripheral item:CBPeripheral,error:Error?) {
        guard central === self.central else { return }
        disconnected(item,"BMS 已断开" + (error.map { "：" + $0.localizedDescription } ?? ""))
    }
    private func disconnected(_ item:CBPeripheral,_ reason:String) {
        // Ignore stale disconnect callbacks for a live peripheral.
        if item === peripheral, item.state != .disconnected { return }
        if disconnecting.remove(item.identifier) != nil {disconnectStartedAt.removeValue(forKey:item.identifier);if enabled,peripheral==nil,automaticReconnect,reconnectWork==nil {scheduleReconnect()};return}
        guard item === peripheral else{return}
        let firstHuangjinRead = selectedFamily == .huangjin && lastValidAt == nil
        clearConnection();guard enabled else{return}
        if firstHuangjinRead { automaticReconnect = false; update(reason+"，首读未成功，已暂停自动重连", phase: .idle); return }
        update(reason+"，等待重连", phase: .reconnecting);scheduleReconnect()
    }
    func peripheral(_ item: CBPeripheral, didModifyServices invalidatedServices: [CBService]) {
        guard enabled, item === peripheral, selectedFamily == .huangjin else { return }
        let affected = invalidatedServices.contains { BMSFamily.normalizedUUID($0.uuid.uuidString) == "FF04" || $0.uuid == Self.hjAuxService }
        if affected { failConnection("黄金锂电 GATT 服务失效，已释放旧通道", phase: .idle) }
    }
    func peripheral(_ item:CBPeripheral,didDiscoverServices error:Error?) {
        guard enabled,item === peripheral,phase == .discovering else{return}
        let wanted=selectedFamily.channels.map{BMSFamily.normalizedUUID($0.service)}
        let services=(item.services ?? []).filter{wanted.contains(BMSFamily.normalizedUUID($0.uuid.uuidString)) || (selectedFamily == .huangjin && $0.uuid == Self.hjAuxService)}
        guard error==nil,!services.isEmpty else{failConnection("未找到所选板型的服务，请核对板型", phase: .needsFamily);return}
        links=[];pendingServices=Set(services.map(ObjectIdentifier.init))
        if selectedFamily == .huangjin {
            hjDiscoveryQueue = services.sorted { ($0.uuid == Self.hjAuxService ? 0 : 1) < ($1.uuid == Self.hjAuxService ? 0 : 1) }
            discoverNextHuangjinService(item)
        } else { for service in services {item.discoverCharacteristics(nil,for:service)} }
    }
    private func discoverNextHuangjinService(_ item: CBPeripheral) {
        guard item === peripheral, !hjDiscoveryQueue.isEmpty else { return }
        let service = hjDiscoveryQueue.removeFirst()
        let uuids = service.uuid == Self.hjAuxService ? [Self.hjAuxNotify] : [CBUUID(string:"FF01"), CBUUID(string:"FF02")]
        item.discoverCharacteristics(uuids, for: service)
    }
    func peripheral(_ item:CBPeripheral,didDiscoverCharacteristicsFor service:CBService,error:Error?) {
        guard enabled,item === peripheral, phase == .discovering, pendingServices.remove(ObjectIdentifier(service)) != nil else{return}
        if selectedFamily == .huangjin, service.uuid == Self.hjAuxService, error == nil {
            hjAuxReader = service.characteristics?.first { $0.uuid == Self.hjAuxNotify && $0.properties.contains(.notify) }
        }
        if error==nil {
            for (priority, channel) in selectedFamily.channels.enumerated() where BMSFamily.normalizedUUID(channel.service)==BMSFamily.normalizedUUID(service.uuid.uuidString) {
                let characteristics=service.characteristics ?? []
                let writers=characteristics.filter { c in
                    (channel.write.isEmpty || BMSFamily.normalizedUUID(c.uuid.uuidString)==BMSFamily.normalizedUUID(channel.write)) && (c.properties.contains(.write)||c.properties.contains(.writeWithoutResponse))
                }
                let readers=characteristics.filter { c in
                    (channel.notify.isEmpty || BMSFamily.normalizedUUID(c.uuid.uuidString)==BMSFamily.normalizedUUID(channel.notify)) && (c.properties.contains(.notify)||c.properties.contains(.indicate))
                }
                for writer in writers {for reader in readers where selectedFamily == .ant || links.count < 24 {
                    if !links.contains(where:{$0.writer === writer && $0.reader === reader}) {links.append(Link(writer:writer,reader:reader,priority:priority))}
                }}
            }
        }
        if pendingServices.isEmpty {
            links.sort { $0.priority < $1.priority }
            if selectedFamily == .ant { links = Array(links.prefix(24)) }
            nextChannel()
        }
        else if selectedFamily == .huangjin { discoverNextHuangjinService(item) }
    }
    private func nextChannel() {
        guard let item=peripheral,item.state == .connected else{return}
        linkIndex += 1
        guard links.indices.contains(linkIndex) else{failConnection("所有候选通道均未收到有效 \(selectedFamily.shortName) 数据，请核对板型、登录信息或结束其他 App 连接", phase: .needsFamily);return}
        let next = links[linkIndex]
        if let reader, reader !== next.reader, reader.isNotifying {
            item.setNotifyValue(false, for: reader)
        }
        writer = next.writer
        reader = next.reader
        sendQueue=[];writePending=false;sample=nil;lastValidAt=nil
        parser=BMSReadOnlyProtocol(family:selectedFamily,password:access?.password,mac:access?.mac)
        channelAt=ProcessInfo.processInfo.systemUptime
        update("正在订阅 \(selectedFamily.shortName) 候选通道 \(linkIndex+1)/\(links.count)…", phase: .subscribing)
        if selectedFamily == .huangjin, let aux = hjAuxReader {
            hjAuxStage = 1
            onLog?("黄金锂电辅助通知 00400003：开启（复现成功会话）")
            item.setNotifyValue(true, for: aux)
        } else if next.reader.isNotifying {
            update("等待校验有效的 \(selectedFamily.shortName) 实时数据…", phase: .waitingForData)
            poll()
        } else {
            item.setNotifyValue(true, for: next.reader)
        }
    }
    func peripheral(_ item:CBPeripheral,didUpdateNotificationStateFor characteristic:CBCharacteristic,error:Error?) {
        guard enabled,item === peripheral, phase == .subscribing else{return}
        if selectedFamily == .huangjin, characteristic === hjAuxReader, hjAuxStage > 0 {
            let stage = hjAuxStage
            onLog?("黄金锂电辅助通知步骤 \(stage)：\(characteristic.isNotifying) \(error?.localizedDescription ?? "")")
            if error == nil, stage == 1, characteristic.isNotifying {
                hjAuxStage = 2; item.setNotifyValue(false, for: characteristic); return
            }
            if error == nil, stage == 2, !characteristic.isNotifying {
                hjAuxStage = 3; item.setNotifyValue(true, for: characteristic); return
            }
            hjAuxStage = 0
            if let reader { item.setNotifyValue(true, for: reader) }
            return
        }
        guard characteristic === reader else{return}
        if selectedFamily == .huangjin {
            let att = error as NSError?
            let compatible = att?.domain == "CBATTErrorDomain" && att?.code == 10
            guard error == nil && characteristic.isNotifying || compatible else {
                failConnection("黄金锂电 FF01 订阅失败：\(error?.localizedDescription ?? "通知未开启")", phase: .needsFamily); return
            }
            hjAllowData = true
            channelAt = ProcessInfo.processInfo.systemUptime
            if compatible { onLog?("黄金锂电 FF01 ATT 0x0A：保留连接，发送一次 DD03 验证实际响应") }
        } else { guard error==nil,characteristic.isNotifying else{nextChannel();return} }
        update("等待校验有效的 \(selectedFamily.shortName) 实时数据…", phase: .waitingForData);poll()
    }
    func peripheral(_ item:CBPeripheral,didUpdateValueFor characteristic:CBCharacteristic,error:Error?) {
        guard enabled,item === peripheral,characteristic === reader, (phase == .waitingForData || phase == .receiving),error==nil,let data=characteristic.value else{return}
        let now=ProcessInfo.processInfo.systemUptime
        if selectedFamily == .huangjin, shouldTraceRaw(at: now) { onLog?("黄金锂电 RX FF01 \(data.count) bytes: " + data.map { String(format:"%02X",$0) }.joined(separator:" ")) }
        for reading in parser.append(data,now:now) {
            sample=ANTBMSSample(reading:reading,uptime:now);lastValidAt=now;lastReadingUptime=now;retryDelay=2
            update("\(selectedFamily.shortName) 实时数据已连接", phase: .receiving)
        }
        poll()
    }
    func peripheral(_ item:CBPeripheral,didWriteValueFor characteristic:CBCharacteristic,error:Error?) {
        guard item === peripheral,characteristic === writer else{return}
        writePending=false
        if error != nil { handleWriteFailure("BMS 读取请求发送失败") } else { pumpWrites() }
    }
    private func handleWriteFailure(_ reason: String) {
        if selectedFamily == .ant, lastValidAt == nil, links.indices.contains(linkIndex + 1) { nextChannel() }
        else { failConnection(reason) }
    }
    func peripheralIsReady(toSendWriteWithoutResponse item:CBPeripheral) {if item === peripheral{pumpWrites()}}
    private func tick() {
        guard enabled else{return}
        let now=ProcessInfo.processInfo.systemUptime
        if parser.halted {
            let message = parser.error ?? "所选板型协议不兼容，请核对配置后重试"
            automaticReconnect = false
            clearConnection(); update(message, phase: selectedFamily == .jbd ? .needsAccess : .needsFamily)
            return
        }
        if selectedFamily == .xiaoha {
            if sample != nil,freshReading==nil {update("小哈广播电量已过期，等待新广播")}
            onChange?();return
        }
        if sample != nil,freshReading==nil,status != "BMS 数据已过期，等待恢复"{update("BMS 数据已过期，等待恢复")}
        if !sendQueue.isEmpty || writePending {
            if now-queuedAt>8{handleWriteFailure("BMS 发送超时");return}
        }
        if let channelAt {
            let firstTimeout=selectedFamily == .yanyang ? 30.0:selectedFamily == .jbd ? 25.0:12.0
            if now-(lastValidAt ?? channelAt)>(lastValidAt == nil ? firstTimeout:12){
                if let error=parser.error{onLog?(error)}
                if selectedFamily == .huangjin { failConnection("黄金锂电未收到有效数据，已停止本次连接", phase: .needsFamily); return }
                if selectedFamily == .ant, lastValidAt != nil {
                    failConnection(CWL("蚂蚁 BMS 实时数据中断，正在重连已选设备"))
                } else {
                    nextChannel()
                }
                return
            }
        } else if let connectedAt,now-connectedAt>15{failConnection("BMS 服务发现或连接超时");return}
        poll()
        if now-lastTickRefresh >= 1 { lastTickRefresh=now; onChange?() }
    }
    private func poll() {
        guard enabled,let item=peripheral,item.state == .connected,(reader?.isNotifying==true || (selectedFamily == .huangjin && hjAllowData)),let writer,
              sendQueue.isEmpty,!writePending,phase == .waitingForData || phase == .receiving else{return}
        let now=ProcessInfo.processInfo.systemUptime
        guard let frame=parser.nextRequest(now:now) else{return}
        if selectedFamily == .huangjin {
            guard writer.properties.contains(.writeWithoutResponse) else { failConnection("黄金锂电 FF02 不支持无响应写入", phase:.needsFamily); return }
            if shouldTraceRaw(at: now) { onLog?("黄金锂电 TX FF02 " + frame.map { String(format:"%02X",$0) }.joined(separator:" ")) }
        }
        guard parser.permitsRequest(frame) else{failConnection("已阻止非读取命令");return}
        let type:CBCharacteristicWriteType=selectedFamily == .huangjin ? .withoutResponse : (writer.properties.contains(.write) ? .withResponse:.withoutResponse)
        let maximum=item.maximumWriteValueLength(for:type)
        guard maximum>0 else{failConnection("BMS 写入长度不可用");return}
        sendQueue=stride(from:0,to:frame.count,by:maximum).map{frame.subdata(in:$0..<min($0+maximum,frame.count))}
        queuedAt=now;pumpWrites()
    }
    private func pumpWrites() {
        guard enabled,let item=peripheral,item.state == .connected,let writer,!writePending else{return}
        let type:CBCharacteristicWriteType=selectedFamily == .huangjin ? .withoutResponse : (writer.properties.contains(.write) ? .withResponse:.withoutResponse)
        while !sendQueue.isEmpty {
            if type == .withoutResponse && !item.canSendWriteWithoutResponse{return}
            let part=sendQueue.removeFirst();writePending=type == .withResponse
            item.writeValue(part,for:writer,type:type)
            if writePending{return}
        }
    }
    private func failConnection(_ message:String, phase: BMSConnectionPhase = .reconnecting) {
        let hj = selectedFamily == .huangjin
        if hj || phase == .needsFamily || phase == .needsAccess { automaticReconnect = false }
        clearConnection(); update(hj && phase == .reconnecting ? message + "，已停止本次连接" : message, phase: hj && phase == .reconnecting ? .idle : phase)
        if automaticReconnect { scheduleReconnect() }
    }
    private func shouldTraceRaw(at now: Double) -> Bool {
        if rawTraceCount < 24 { rawTraceCount += 1; return true }
        if now >= nextRawTrace { nextRawTrace = now + 15; rawTraceUntil = now + 1 }
        return now < rawTraceUntil
    }
    private func clearConnection() {
        rawTraceCount = 0; nextRawTrace = 0; rawTraceUntil = 0
        let previous=peripheral
        peripheral=nil;writer=nil;reader=nil;sample=nil;connectedAt=nil;channelAt=nil;lastValidAt=nil
        hjAuxReader=nil;hjAuxStage=0;hjAllowData=false;hjDiscoveryQueue=[]
        links=[];linkIndex = -1;pendingServices.removeAll();writePending=false;sendQueue=[];access=nil
        parser=BMSReadOnlyProtocol(family:.ant)
        previous?.delegate=nil
        if let previous,previous.state != .disconnected{disconnecting.insert(previous.identifier);disconnectStartedAt[previous.identifier]=ProcessInfo.processInfo.systemUptime;central?.cancelPeripheralConnection(previous)}
    }
    private func scheduleReconnect(){
        guard enabled,automaticReconnect,selectedID != nil,reconnectWork==nil,central?.state == .poweredOn else{return}
        reconnectGeneration=UUID();let generation=reconnectGeneration
        let retry=DispatchWorkItem{[weak self] in guard let self,self.reconnectGeneration==generation,self.reconnectWork != nil else{return};self.reconnectWork=nil;self.connectRememberedOrScan()}
        reconnectWork=retry;queue.asyncAfter(deadline:.now()+retryDelay,execute:retry);retryDelay=min(30,retryDelay*2)
    }
    private func update(_ message:String, phase: BMSConnectionPhase? = nil) {
        if let phase { self.phase = phase }
        if message != status { status=message;onLog?(message) }
        onChange?()
    }
}

/// UI-facing facade. Only value types cross the worker boundary. All CoreBluetooth operations,
/// including polling, scans and reconnect timers, stay on the same serial utility queue.
final class ANTBMSClient {
    typealias Device = ANTBMSWorker.Device
    private struct Snapshot {
        let phase: BMSConnectionPhase
        let isConfirmingSelection: Bool
        let isScanning: Bool
        let isManualRetryBlocked: Bool
        let savedID: UUID?
        let savedName: String
        let savedFamily: BMSFamily?
        let selectedID: UUID?
        let selectedName: String
        let selectedFamily: BMSFamily
        let sample: ANTBMSSample?
        let status: String
        let presentation: BMSConnectionPresentation
        let devices: [Device]
        init(_ worker: ANTBMSWorker) {
            phase = worker.phase; isConfirmingSelection = worker.isConfirmingSelection
            isScanning = worker.isScanning; isManualRetryBlocked = worker.isManualRetryBlocked
            savedID = worker.savedID; savedName = worker.savedName; savedFamily = worker.savedFamily
            selectedID = worker.selectedID; selectedName = worker.selectedName; selectedFamily = worker.selectedFamily
            sample = worker.sample; status = worker.status; presentation = worker.presentation; devices = worker.devices
        }
    }
    private let queue = DispatchQueue(label: "Axilane.bms.telemetry", qos: .utility, autoreleaseFrequency: .workItem)
    private let worker: ANTBMSWorker
    private let delivery = LatestWork<(UInt64, Snapshot)>()
    // snapshot and deliveredRevision: main queue only. revision and publishPending: worker queue only.
    private var snapshot: Snapshot
    private var deliveredRevision: UInt64 = 0
    private var revision: UInt64 = 0
    private var publishPending = false
    private var observers: [NSObjectProtocol] = []
    var onChange: (() -> Void)?
    var onLog: ((String) -> Void)?

    init(defaults: UserDefaults = .standard) {
        let foreground = UIApplication.shared.applicationState == .active
        let q = queue
        let initial = q.sync { () -> (ANTBMSWorker, Snapshot) in
            let worker = ANTBMSWorker(defaults: defaults, queue: q, foreground: foreground)
            return (worker, Snapshot(worker))
        }
        worker = initial.0; snapshot = initial.1
        q.sync {
            worker.onChange = { [weak self] in self?.scheduleSnapshot() }
            worker.onLog = { [weak self] message in DispatchQueue.main.async { [weak self] in self?.onLog?(message) } }
        }
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in self?.setForeground(true) })
        observers.append(nc.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in self?.setForeground(false) })
    }
    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
        let w = worker
        queue.async { w.onChange = nil; w.onLog = nil; w.stop() }
    }
    private func setForeground(_ active: Bool) { queue.async { [worker] in worker.setForeground(active) } }
    private func scheduleSnapshot() {
        dispatchPrecondition(condition: .onQueue(queue))
        guard !publishPending else { return }
        publishPending = true
        queue.asyncAfter(deadline: .now() + .milliseconds(250)) { [weak self] in
            guard let self else { return }
            self.publishPending = false
            self.revision &+= 1
            self.delivery.submit((self.revision, Snapshot(self.worker)), on: .main) { [weak self] value in
                guard let self, value.0 >= self.deliveredRevision else { return }
                self.deliveredRevision = value.0; self.snapshot = value.1; self.onChange?()
            }
        }
    }
    // Manual UI commands need immediate results (selection/confirmation/errors). They execute on
    // the worker, return a value snapshot, and supersede any earlier scheduled notification.
    private func command<T>(_ body: (ANTBMSWorker) throws -> T) rethrows -> T {
        let result = try queue.sync { () -> (T, UInt64, Snapshot) in
            let value = try body(worker)
            revision &+= 1
            return (value, revision, Snapshot(worker))
        }
        deliveredRevision = result.1; snapshot = result.2
        return result.0
    }
    var phase: BMSConnectionPhase { snapshot.phase }
    var isConfirmingSelection: Bool { snapshot.isConfirmingSelection }
    var isScanning: Bool { snapshot.isScanning }
    var isManualRetryBlocked: Bool { snapshot.isManualRetryBlocked }
    var savedID: UUID? { snapshot.savedID }
    var savedName: String { snapshot.savedName }
    var savedFamily: BMSFamily? { snapshot.savedFamily }
    var selectedID: UUID? { snapshot.selectedID }
    var selectedName: String { snapshot.selectedName }
    var selectedFamily: BMSFamily { snapshot.selectedFamily }
    var freshReading: ANTBMSReading? {
        guard let sample = snapshot.sample, sample.isFresh(at: ProcessInfo.processInfo.systemUptime) else { return nil }
        return sample.reading
    }
    var sample: ANTBMSSample? { snapshot.sample }
    var status: String { snapshot.status }
    var presentation: BMSConnectionPresentation { snapshot.presentation }
    var devices: [Device] { snapshot.devices }
    func rememberedFamily(for id: UUID) -> BMSFamily? { queue.sync { worker.rememberedFamily(for: id) } }
    func start() { command { $0.start() } }
    func stop() { command { $0.stop() } }
    func scan() { command { $0.scan() } }
    @discardableResult func select(_ id: UUID, family: BMSFamily? = nil, requiresConfirmation: Bool = false) -> Bool { command { $0.select(id, family: family, requiresConfirmation: requiresConfirmation) } }
    @discardableResult func confirmSelection() -> Bool { command { $0.confirmSelection() } }
    func cancelSelection() { command { $0.cancelSelection() } }
    func retry() { command { $0.retry() } }
    func cancelConnection() { command { $0.cancelConnection() } }
    func setFamily(_ family: BMSFamily) { command { $0.setFamily(family) } }
    func saveAccess(password: String, mac: String) throws { try command { try $0.saveAccess(password: password, mac: mac) } }
    func forget() { command { $0.forget() } }
    func restoreSelection(id: UUID?, name: String?, family: String? = nil) { command { $0.restoreSelection(id: id, name: name, family: family) } }
}
