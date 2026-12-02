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
        let base = "https://github.com/oooooohmygad/MotoLink/releases/download/v1.0.1.13/"
        let api = "https://api.github.com/repos/oooooohmygad/MotoLink/releases/latest"
        let checksum = String(repeating: "a", count: 64)
        var manifest: [String: Any] = ["schemaVersion": 1, "product": "MotoLink", "platform": "ios",
            "version": "1.0.1.13", "build": 13, "minimumOSVersion": "16.4", "releaseTag": "v1.0.1.13",
            "ipaName": "MotoLink.ipa", "size": 100, "sha256": checksum, "notes": "Short summary"]
        var release: [String: Any] = ["id": 1, "tag_name": "v1.0.1.13", "body": "Full release notes",
            "draft": false, "prerelease": false, "assets": [
                ["id": 2, "name": "MotoLink.ipa", "size": 100, "browser_download_url": base + "MotoLink.ipa"],
                ["id": 3, "name": "ios-update.json", "size": 800, "browser_download_url": base + "ios-update.json"]]]
        func publish() throws {
            UpdateStub.responses[api] = (200, try JSONSerialization.data(withJSONObject: release))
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
        let suite = "MotoLink.UpdateSmoke." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let policy = AppUpdatePolicy(defaults: defaults)
        assert(policy.shouldOffer(latest, installedVersion: "1.0.1.12", installedBuild: 12))
        assert(!policy.shouldOffer(latest, installedVersion: "1.0.1.13", installedBuild: 13))
        assert(!policy.shouldOffer(latest, installedVersion: "1.0.1.14", installedBuild: 14))
        var lowerVersion = latest
        lowerVersion.update = IOSUpdateMetadata(schemaVersion: 1, product: "MotoLink", platform: "ios", version: "0.1.0.14",
            build: 14, minimumOSVersion: "16.4", releaseTag: "v0.1.0.14", ipaName: "MotoLink.ipa", size: 100, sha256: checksum, notes: "Test")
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
        manifest["product"] = "OtherApp"
        try publish()
        do { _ = try await service.latest(); fatalError("Foreign product accepted") }
        catch ReleaseError.invalid {}
        manifest["product"] = "MotoLink"
        manifest["size"] = 101
        try publish()
        do { _ = try await service.latest(); fatalError("Mismatched IPA size accepted") }
        catch ReleaseError.invalid {}
        release["assets"] = [["id": 2, "name": "MotoLink.ipa", "size": 100, "browser_download_url": base + "MotoLink.ipa"]]
        try publish()
        do { _ = try await service.latest(); fatalError("Missing manifest accepted") }
        catch ReleaseError.missingMetadata {}
        let feedURL = "https://github.com/oooooohmygad/MotoLink/releases.atom"
        let feed = #"<feed><entry><link href="https://github.com/oooooohmygad/MotoLink/releases/tag/v1.0.1.13"/></entry></feed>"#
        UpdateStub.responses[feedURL] = (200, Data(feed.utf8))
        manifest["size"] = 100
        for status in [403, 429] {
            try publish()
            UpdateStub.responses[api] = (status, Data())
            let fallback = try await service.latest()
            assert(fallback.ipa?.browser_download_url.absoluteString == base + "MotoLink.ipa" && fallback.ipa?.sha256 == checksum)
            let fallbackTag = try await service.latestTag()
            assert(fallbackTag == "v1.0.1.13")
        }
        manifest["build"] = 14
        try publish()
        UpdateStub.responses[api] = (403, Data())
        do { _ = try await service.latest(); fatalError("Fallback accepted mismatched revision") }
        catch ReleaseError.invalid {}
        print("JSON discovery, strict validation, version-first ordering, ignore and fetch-count checks passed")
    }
}
