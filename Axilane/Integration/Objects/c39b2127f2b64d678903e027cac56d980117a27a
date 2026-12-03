import XCTest
@testable import TDSCarKitCore
final class HuangjinTests: XCTestCase {
    func testActualIOSLogFragments() {
        let p = BMSReadOnlyProtocol(family: .huangjin)
        XCTAssertEqual(p.nextRequest(now: 0), Data([0xdd,0xa5,3,0,0xff,0xfd,0x77]))
        let parts = ["DD03002D1F320000176517700014348800000000", "000033640318030B980B8B0B9700000017701765", "00BB00001800000040F90977"].map { Data(BMSReadOnlyProtocol.hex($0)!) }
        XCTAssertTrue(p.append(parts[0], now: 0.062).isEmpty)
        XCTAssertTrue(p.append(parts[1], now: 0.062).isEmpty)
        let r = p.append(parts[2], now: 0.062).first
        XCTAssertEqual(r?.family, .huangjin)
        XCTAssertEqual(r?.voltage ?? 0, 79.86, accuracy: 0.001)
        XCTAssertEqual(r?.remainingAh ?? 0, 59.89, accuracy: 0.001)
        XCTAssertEqual(r?.stateOfCharge, 100)
        XCTAssertEqual(r?.extraDetails["串数"], "24")
        XCTAssertEqual(p.nextRequest(now: 1), Data([0xdd,0xa5,4,0,0xff,0xfc,0x77]))
        // Historical captured DD04 fixture (not from this successful iPhone session).
        let cells = Data(BMSReadOnlyProtocol.hex("DD0400300CF80CF90CF80CF80CF90CF90CF90CF90CF90CF90CF80CFA0CF90CF90CFA0CF90CF90CF90CF90CFA0CF90CF90CF90CFAE75877")!)
        XCTAssertEqual(cells.count,55)
        XCTAssertTrue(p.append(cells.prefix(20),now:1.1).isEmpty)
        XCTAssertTrue(p.append(cells.dropFirst(20).prefix(20),now:1.2).isEmpty)
        XCTAssertTrue(p.append(cells.dropFirst(40),now:1.3).isEmpty)
        XCTAssertEqual(p.nextRequest(now:2), Data([0xdd,0xa5,3,0,0xff,0xfd,0x77]))
        let next = p.append(parts.reduce(Data(),+),now:2.1).first
        XCTAssertEqual(next?.cells.count,24)
        XCTAssertEqual(next?.cells.first ?? nil,3.32)
    }
    func testOnlyReadCommandsAndSupportedScan() {
        XCTAssertEqual(BMSFamily.identify(name:"03HJEBG5B-M051AJ00001639"), .huangjin)
        XCTAssertEqual(BMSFamily.identify(name:"", services:["0000FF04-0000-1000-8000-00805F9B34FB"]), .huangjin)
        XCTAssertNil(BMSFamily.identify(name:"Other Bluetooth", services:["1812"]))
        XCTAssertFalse(BMSReadOnlyProtocol.permits(Data([0xdd,0x5a,3,0,0xff,0xfd,0x77]), family:.huangjin))
    }
    func testFirstReadTimeoutStops() {
        let p = BMSReadOnlyProtocol(family:.huangjin)
        XCTAssertNotNil(p.nextRequest(now:0)); XCTAssertNil(p.nextRequest(now:4)); XCTAssertTrue(p.halted)
    }
    func testCorruptFrameRejected() {
        let p = BMSReadOnlyProtocol(family:.huangjin)
        _ = p.nextRequest(now:0)
        let invalid = Data(BMSReadOnlyProtocol.hex("DD03002D1F320000176517700014348800000000000033640318030B980B8B0B970000001770176500BB00001800000040F90877")!)
        XCTAssertTrue(p.append(invalid,now:0.1).isEmpty)
    }
}
