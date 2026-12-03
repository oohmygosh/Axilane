import Foundation

// FF04 observed 2026-11-08 and 2026-12-01 on iPhone. No auth, configuration or control.
extension BMSReadOnlyProtocol {
    func drainHuangjin(_ now: Double) -> [ANTBMSReading] {
        guard buffer.first == 0xdd else { buffer.removeFirst(); return [] }
        guard buffer.count >= 4 else { return [] }
        let command = Int(buffer[1]), count = Int(buffer[3]), total = count + 7
        guard command == 3 || command == 4 else { buffer.removeFirst(); return [] }
        // A zero-status frame must have a plausible payload length. Error frames may be empty.
        if buffer[2] == 0, (command == 3 && count < 23 || command == 4 && !(2...64).contains(count) || command == 4 && count % 2 != 0) {
            buffer.removeFirst(); error = "黄金锂电响应长度异常"; return []
        }
        guard buffer.count >= total else { return [] }
        let frame = Array(buffer.prefix(total)), d = BMSBytes(Array(frame[4..<4+count]))
        let checksum = frame[2..<4+count].reduce(UInt16(0)) { $0 &+ UInt16($1) }
        guard frame.last == 0x77, UInt16(BMSBytes(frame).be16(total-3)) == 0 &- checksum else {
            buffer.removeFirst(); error = "黄金锂电校验失败"; return []
        }
        buffer.removeFirst(total)
        guard pending == command else { return [] }
        guard frame[2] == 0 else { error = "黄金锂电响应状态错误：\(frame[2])"; return [] }
        if command == 3 {
            guard count >= 23, (1...32).contains(d.u8(21)), d.u8(22) <= 16, count >= 23 + d.u8(22)*2, d.u8(19) <= 100, d.be16(0) > 0 else { return [] }
            let scale = 0.01 // The captured FF04 layout uses centi-units; do not infer scale from MOS bits.
            let n = d.u8(21), ntc = d.u8(22)
            var v = BMSValues()
            v.voltage = Double(d.be16(0))/100; v.current = Double(d.bi16(2))*scale
            v.remaining = Double(d.be16(4))*scale; v.capacity = Double(d.be16(6))*scale; v.soc = d.u8(19)
            v.protection = UInt64(d.be16(16))
            v.temperatures = (0..<ntc).map { i in
                let raw = d.be16(23+2*i); return raw == 0 || raw == 65535 ? nil : Double(raw-2731)/10
            }
            if now - auxiliaryAt <= 5, huangjinCellCount == n { v.cells = values.cells }
            huangjinCellCount = n
            v.details = ["协议":"黄金锂电 JBD DD03/DD04", "电流方向":"未确认（原始符号）", "电流原始值":String(d.bi16(2)), "循环次数":String(d.be16(8)), "串数":String(n), "软件版本":"\(d.u8(18)>>4).\(d.u8(18)&15)", "均衡位":String(format:"%08X",d.be32(12)), "MOS":"充电 \(d.u8(20)&1 != 0 ? "开" : "关") / 放电 \(d.u8(20)&2 != 0 ? "开" : "关")"]
            let date = d.be16(10)
            if (1...12).contains(date>>5&15), (1...31).contains(date&31) { v.details["生产日期"] = String(format:"%04d-%02d-%02d",2000+(date>>9),date>>5&15,date&31) }
            v.details["扩展原始数据"] = d.b.dropFirst(23+ntc*2).map { String(format:"%02X",$0) }.joined()
            values = v; mainAt = now; step = 1; complete(now:now)
            return [v.reading(.huangjin)]
        }
        guard count >= 2, count <= 64, count % 2 == 0, count/2 == huangjinCellCount, now-mainAt <= 5 else { return [] }
        values.cells = stride(from:0,to:count,by:2).map { i in let raw = d.be16(i); return (500...6000).contains(raw) ? Double(raw)/1000 : nil }
        auxiliaryAt = now; step = 0; complete(now:now)
        nextAt = max(now + 0.3,mainAt + 1)
        // Cells are applied to the next main reading, without extending basic telemetry freshness.
        return []
    }
}
