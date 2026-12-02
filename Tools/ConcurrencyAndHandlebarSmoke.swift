import Foundation

@main struct ConcurrencyAndHandlebarSmoke {
    static func main() {
        let queue = DispatchQueue(label: "test.latest")
        let gate = DispatchSemaphore(value: 0)
        let entered = DispatchSemaphore(value: 0)
        queue.async { entered.signal(); gate.wait() }
        entered.wait()
        let mailbox = LatestWork<Int>()
        var received: [Int] = []
        for n in 0..<10_000 { mailbox.submit(n, on: queue) { received.append($0) } }
        gate.signal()
        queue.sync { precondition(received == [9_999], "latest-only coalescing") }
        mailbox.submit(10_000, on: queue) { received.append($0) }
        queue.sync { precondition(received == [9_999, 10_000], "next delivery") }
        print("PASS latest-only delivery: 10,000 queued submissions -> one newest value")
        let optionalMailbox = LatestWork<(Int?, Int)>()
        var cleared = false
        optionalMailbox.submit((nil, 1), on: queue) { cleared = $0.0 == nil && $0.1 == 1 }
        queue.sync { precondition(cleared, "overlay removal must survive coalescing") }
        print("PASS nil overlay removal delivered")
        let engine = HandlebarGestureEngine()
        precondition(engine.handle(.forward, atMs: 1_000).isEmpty)
        precondition(engine.tick(atMs: 1_300).map(\.control) == [.knobNext])
        print("PASS forward single tap")
        engine.reset()
        precondition(engine.handle(.backward, atMs: 2_000).isEmpty)
        precondition(engine.handle(.backward, atMs: 2_100).map(\.control) == [.back])
        precondition(engine.tick(atMs: 2_500).isEmpty)
        print("PASS backward double tap -> CarPlay back, no extra single")
        engine.reset()
        precondition(engine.handle(.forwardHoldBegan, atMs: 3_000).isEmpty)
        precondition(engine.tick(atMs: 3_600).map(\.control) == [.siri])
        precondition(engine.handle(.forwardHoldBegan, atMs: 3_700).isEmpty)
        precondition(engine.nextDeadlineMs() == nil)
        precondition(engine.tick(atMs: 4_500).isEmpty)
        precondition(engine.handle(.forwardHoldEnded, atMs: 4_600).isEmpty)
        print("PASS repeated hold-began does not create a second long action")
        engine.reset()
        _ = engine.handle(.select, atMs: 5_000)
        engine.reset()
        precondition(engine.tick(atMs: 6_000).isEmpty)
        print("PASS session reset cancels pending gesture")
    }
}
