import Foundation

final class UpdateStub: URLProtocol {
    static var responses: [String: (Int, Data)] = [:]
    static var requests: [String] = []
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let url = request.url!
        Self.requests.append(url.absoluteString)
        let (status, data) = Self.responses[url.absoluteString] ?? (404, Data())
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@main
struct UpdateSmoke {
    static func main() async throws {
        assert(AxilaneAppVersion.installed(info: ["CWReleaseVersion": "1.0.0.0", "CFBundleShortVersionString": "1.0.0", "CFBundleVersion": "3"]) == "1.0.0.3")
        assert(AxilaneAppVersion.installed(info: ["CFBundleShortVersionString": "1.0.0", "CFBundleVersion": "2"]) == "1.0.0.2")
        assert(AxilaneAppVersion.installed(info: ["CWReleaseVersion": "1.0.1", "CFBundleShortVersionString": "1.0.1", "CFBundleVersion": "20"]) == "1.0.1")
        let base = "https://github.com/oooooohmygad/Axilane/releases/download/ios-v1.0.1.13/"
        let api = "https://api.github.com/repos/oooooohmygad/Axilane/releases?per_page=30&page=1"
        let checksum = String(repeating: "a", count: 64)
        var manifest: [String: Any] = ["schemaVersion": 1, "product": "Axilane", "platform": "ios", "bundleIdentifier": "com.hanlinlin.axilane",
            "version": "1.0.1.13", "build": 13, "minimumOSVersion": "16.4", "releaseTag": "ios-v1.0.1.13",
            "ipaName": "Axilane.ipa", "size": 100, "sha256": checksum, "notes": "Short summary"]
        var release: [String: Any] = ["id": 1, "tag_name": "ios-v1.0.1.13", "body": "Full release notes",
            "draft": false, "prerelease": false, "assets": [
                ["id": 2, "name": "Axilane.ipa", "size": 100, "browser_download_url": base + "Axilane.ipa"],
                ["id": 3, "name": "ios-update.json", "size": 800, "browser_download_url": base + "ios-update.json"]]]
        func publish() throws {
            let android: [String: Any] = ["id": 9, "tag_name": "android-v9.0.0.1", "draft": false,
                "prerelease": false, "assets": []]
            UpdateStub.responses[api] = (200, try JSONSerialization.data(withJSONObject: [android, release]))
            UpdateStub.responses[base + "ios-update.json"] = (200, try JSONSerialization.data(withJSONObject: manifest))
        }
        try publish()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [UpdateStub.self]
        let service = AppReleaseService(session: URLSession(configuration: configuration))
        let latest = try await service.latest()
        assert(latest.update?.notes == "Short summary" && latest.body == "Full release notes")
        assert(latest.ipa?.sha256 == checksum)
        assert(latest.update?.localizedNotes(english: true) == "Short summary")
        manifest["notesEn"] = "English summary"
        try publish()
        let bilingual = try await service.latest()
        assert(bilingual.update?.localizedNotes(english: true) == "English summary")
        assert(bilingual.update?.localizedNotes(english: false) == "Short summary")
        manifest["notesEn"] = "  \n "
        try publish()
        let blankEnglish = try await service.latest()
        assert(blankEnglish.update?.localizedNotes(english: true) == "Short summary")
        manifest.removeValue(forKey: "notesEn")
        try publish()
        UpdateStub.requests.removeAll()
        _ = try await service.latest()
        let suite = "Axilane.UpdateSmoke." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let policy = AppUpdatePolicy(defaults: defaults)
        assert(policy.shouldOffer(latest, installedVersion: "1.0.1.12", installedBuild: 12))
        assert(!policy.shouldOffer(latest, installedVersion: "1.0.1.13", installedBuild: 13))
        assert(!policy.shouldOffer(latest, installedVersion: "1.0.1.14", installedBuild: 14))
        var lowerVersion = latest
        lowerVersion.update = IOSUpdateMetadata(schemaVersion: 1, product: "Axilane", platform: "ios", version: "0.1.0.14",
            build: 14, minimumOSVersion: "16.4", releaseTag: "v0.1.0.14", ipaName: "Axilane.ipa", size: 100, sha256: checksum, notes: "Test")
        assert(!policy.shouldOffer(lowerVersion, installedVersion: "1.0.1.13", installedBuild: 13), "Reject older version even with larger revision")
        policy.ignore(latest)
        assert(!policy.shouldOffer(latest, installedVersion: "1.0.1.12", installedBuild: 12))
        assert(policy.shouldOffer(lowerVersion, installedVersion: "0.0.9.99", installedBuild: 99), "Newer version wins even when revision resets")
        policy.succeeded(now: 100_000)
        assert(!policy.shouldCheck(now: 100_001))
        assert(policy.shouldCheck(now: 100_000 + 86400))
        _ = try await service.latest()
        assert(UpdateStub.requests.filter { $0 == base + "ios-update.json" }.count == 2)
        _ = try await service.latestTag()
        assert(UpdateStub.requests.filter { $0 == base + "ios-update.json" }.count == 2, "Browsing history must not count as checking")
        manifest["bundleIdentifier"] = "com.other.app"
        try publish()
        do { _ = try await service.latest(); fatalError("Foreign bundle identity accepted") }
        catch ReleaseError.invalid {}
        manifest["bundleIdentifier"] = "com.hanlinlin.axilane"
        manifest["product"] = "OtherApp"
        try publish()
        do { _ = try await service.latest(); fatalError("Foreign product accepted") }
        catch ReleaseError.invalid {}
        manifest["product"] = "Axilane"
        manifest["size"] = 101
        try publish()
        do { _ = try await service.latest(); fatalError("Mismatched IPA size accepted") }
        catch ReleaseError.invalid {}
        release["assets"] = [["id": 2, "name": "Axilane.ipa", "size": 100, "browser_download_url": base + "Axilane.ipa"]]
        try publish()
        do { _ = try await service.latest(); fatalError("Missing manifest accepted") }
        catch ReleaseError.missing {}
        let feedURL = "https://github.com/oooooohmygad/Axilane/releases.atom"
        let feed = #"<feed><entry><link href="https://github.com/oooooohmygad/Axilane/releases/tag/android-v9.0.0.1"/></entry><entry><link href="https://github.com/oooooohmygad/Axilane/releases/tag/ios-v1.0.1.13"/></entry></feed>"#
        UpdateStub.responses[feedURL] = (200, Data(feed.utf8))
        manifest["size"] = 100
        for status in [403, 429] {
            try publish()
            UpdateStub.responses[api] = (status, Data())
            let fallback = try await service.latest()
            assert(fallback.ipa?.browser_download_url.absoluteString == base + "Axilane.ipa" && fallback.ipa?.sha256 == checksum)
            let fallbackTag = try await service.latestTag()
            assert(fallbackTag == "ios-v1.0.1.13")
        }
        manifest["build"] = 14
        try publish()
        UpdateStub.responses[api] = (403, Data())
        do { _ = try await service.latest(); fatalError("Fallback accepted mismatched revision") }
        catch ReleaseError.invalid {}
        print("JSON discovery, strict validation, version-first ordering, ignore and fetch-count checks passed")
    }
}
