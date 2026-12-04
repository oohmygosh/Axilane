import Foundation
import CryptoKit

enum AxilaneAppVersion {
    static func installed(info: [String: Any] = Bundle.main.infoDictionary ?? [:]) -> String {
        let short = info["CFBundleShortVersionString"] as? String ?? ""
        let build = info["CFBundleVersion"] as? String ?? ""
        if let release = info["CWReleaseVersion"] as? String, release == short,
           short.split(separator: ".", omittingEmptySubsequences: false).count == 3,
           ReleaseVersion(short) != nil, let n = Int(build), n > 0 { return short }
        let native = short + "." + build
        if short.split(separator: ".").count == 3, native.split(separator: ".").count == 4,
           ReleaseVersion(native) != nil, let n = Int(build), n > 0 {
            return native
        }
        if let release = info["CWReleaseVersion"] as? String, release.split(separator: ".").count == 4,
           ReleaseVersion(release) != nil { return release }
        return "—"
    }
}

struct AppRelease: Decodable, Identifiable, Sendable {
    struct Asset: Decodable, Identifiable, Sendable {
        let id: Int
        let name: String
        let size: Int64
        let browser_download_url: URL
        let digest: String?

        var sha256: String? {
            guard let digest, digest.hasPrefix("sha256:") else { return nil }
            let value = String(digest.dropFirst(7)).lowercased()
            return value.count == 64 && value.utf8.allSatisfy {
                (48...57).contains($0) || (97...102).contains($0)
            } ? value : nil
        }
    }

    let id: Int
    let tag_name: String
    let name: String?
    let body: String?
    let published_at: Date?
    let draft: Bool
    let prerelease: Bool
    let assets: [Asset]
    var update: IOSUpdateMetadata?

    static let repository = URL(string: "https://github.com/oooooohmygad/Axilane")!
    var version: String { tag_name.hasPrefix("ios-v") ? String(tag_name.dropFirst(5)) : tag_name.hasPrefix("v") ? String(tag_name.dropFirst()) : "" }
    var releaseBuild: Int? {
        // 版本号已自带修订位（如 1.0.0.1），tag 就是 v{version}；build 仅供包内比较。
        guard version.split(separator: ".", omittingEmptySubsequences: false).count == 4,
              let parsed = ReleaseVersion(version), let revision = parsed.components.last, revision > 0 else { return nil }
        return revision
    }
    var pageURL: URL { Self.repository.appendingPathComponent("releases/tag").appendingPathComponent(tag_name) }
    var isStable: Bool { !draft && !prerelease && ReleaseVersion(version) != nil && (releaseBuild != nil || (tag_name.hasPrefix("ios-v") && version.split(separator: ".", omittingEmptySubsequences: false).count == 3)) }
    var ipa: Asset? {
        let expected = Self.repository.appendingPathComponent("releases/download").appendingPathComponent(tag_name)
        return assets.first {
            (update == nil || $0.name == update?.ipaName) && $0.name.lowercased().hasSuffix(".ipa") && !$0.name.contains("/") && !$0.name.contains("\\")
                && $0.size > 0 && $0.size <= 500 * 1024 * 1024
                && $0.browser_download_url == expected.appendingPathComponent($0.name)
        }
    }
}

struct IOSUpdateMetadata: Codable, Sendable {
    let schemaVersion: Int
    let product: String
    let platform: String
    let version: String
    let build: Int
    let minimumOSVersion: String
    let releaseTag: String
    let ipaName: String
    let size: Int64
    let sha256: String
    let notes: String
    var notesEn: String? = nil
    var bundleIdentifier: String? = nil

    func localizedNotes(english: Bool = AxilaneLanguage.isEnglish) -> String {
        guard english, let translated = notesEn?.trimmingCharacters(in: .whitespacesAndNewlines),
              !translated.isEmpty else { return notes }
        return translated
    }

    func validate(for release: AppRelease) throws {
        var specifiedRelease = release
        specifiedRelease.update = self
        guard schemaVersion == 1, product == "Axilane", platform == "ios", bundleIdentifier == "com.hanlinlin.axilane", build > 0, (release.releaseBuild.map { $0 == build } ?? (release.isStable && version.split(separator: ".").count == 3)),
              ReleaseVersion(version) != nil, version == release.version, releaseTag == release.tag_name,
              ReleaseVersion(minimumOSVersion) != nil, !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              sha256.count == 64, sha256.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
              release.assets.filter({ $0.name == ipaName }).count == 1,
              let ipa = specifiedRelease.ipa, ipa.name == ipaName, ipa.size == size,
              ipa.digest == nil || ipa.sha256 == sha256 else { throw ReleaseError.invalid }
    }
}

struct ReleaseVersion: Comparable {
    let components: [Int]
    init?(_ value: String) {
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        // 1–4 段：系统版本可能写作 "16" 或 "16.4"，发布版本为 3 段（上游）
        // 或 4 段（含本仓库修订，如 1.0.0.1）。
        guard (1...4).contains(parts.count) else { return nil }
        let numbers = parts.compactMap { part -> Int? in
            guard !part.isEmpty, part.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
            return Int(part)
        }
        guard numbers.count == parts.count else { return nil }
        components = numbers + Array(repeating: 0, count: 4 - numbers.count)
    }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.components.lexicographicallyPrecedes(rhs.components) }
}

enum ReleaseError: LocalizedError {
    case missing, missingMetadata, invalid, response(Int), checksum, fileSize

    var errorDescription: String? {
        switch self {
        case .missing: return CWL("GitHub 暂无公开版本。")
        case .missingMetadata: return CWL("当前公开版本尚未提供 ios-update.json，请在 GitHub 查看发布记录。")
        case .invalid: return CWL("版本信息无效，请查看 GitHub 发布记录。")
        case .response(let status) where status == 403 || status == 429:
            return CWL("GitHub 暂时限制了请求，请稍后重试。")
        case .response(let status): return CWL("服务器返回 {1}，请稍后重试。", [String(describing: status)])
        case .checksum: return CWL("文件校验失败，请重新下载。")
        case .fileSize: return CWL("下载文件大小异常，请重新下载。")
        }
    }
}

struct AppReleaseService {
    struct Page {
        let releases: [AppRelease]
        let hasNext: Bool
    }
    let session: URLSession
    init(session: URLSession = .shared) { self.session = session }

    /// GitHub 匿名 API 每 IP 每小时仅 60 次，共享出口很容易触发 403/429。
    /// 这条回退路径只用 github.com 的 atom feed 与发布资产直链，不消耗 API 额度。
    private func latestWithoutAPI() async throws -> AppRelease {
        let feedURL = AppRelease.repository.appendingPathComponent("releases.atom")
        let (feedData, _) = try await read(feedURL.absoluteString, allowGitHubWeb: true)
        guard feedData.count <= 512 * 1024,
              let feed = String(data: feedData, encoding: .utf8) else { throw ReleaseError.invalid }
        guard let tag = Self.firstReleaseTag(in: feed), !tag.isEmpty else { throw ReleaseError.missing }

        let base = AppRelease.repository.appendingPathComponent("releases/download").appendingPathComponent(tag)
        let manifestURL = base.appendingPathComponent("ios-update.json")
        let (metadataData, _) = try await read(manifestURL.absoluteString, allowGitHubWeb: true)
        guard metadataData.count <= 128 * 1024 else { throw ReleaseError.invalid }
        let metadata = try JSONDecoder().decode(IOSUpdateMetadata.self, from: metadataData)
        let expectedVersion = tag.hasPrefix("ios-v") ? String(tag.dropFirst(5)) : tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard metadata.releaseTag == tag, metadata.version == expectedVersion,
              ReleaseVersion(metadata.version) != nil else { throw ReleaseError.invalid }

        let ipaURL = base.appendingPathComponent(metadata.ipaName)
        let release = AppRelease(id: 0, tag_name: tag, name: "Axilane \(metadata.version)", body: metadata.notes,
                                 published_at: nil, draft: false, prerelease: false,
                                 assets: [AppRelease.Asset(id: 0, name: metadata.ipaName, size: metadata.size,
                                                           browser_download_url: ipaURL, digest: "sha256:" + metadata.sha256)],
                                 update: nil)
        guard release.isStable else { throw ReleaseError.invalid }
        try metadata.validate(for: release)
        var result = release
        result.update = metadata
        return result
    }

    func latest() async throws -> AppRelease {
        var release: AppRelease
        do { release = try await publishedLatest() }
        catch ReleaseError.response(let status) where status == 403 || status == 429 {
            return try await latestWithoutAPI()
        }
        let manifests = release.assets.filter { $0.name == "ios-update.json" }
        guard !manifests.isEmpty else { throw ReleaseError.missingMetadata }
        let address = AppRelease.repository.appendingPathComponent("releases/download")
            .appendingPathComponent(release.tag_name).appendingPathComponent("ios-update.json")
        guard manifests.count == 1, manifests[0].browser_download_url == address,
              manifests[0].size > 0, manifests[0].size <= 128 * 1024 else { throw ReleaseError.invalid }
        // Fetch on every actual check, even when already current. The attachment's download_count
        // is only an approximate request count, not unique users or guaranteed successful checks.
        let (metadataData, _) = try await read(address.absoluteString, allowGitHubWeb: true)
        guard metadataData.count <= 128 * 1024 else { throw ReleaseError.invalid }
        let metadata = try JSONDecoder().decode(IOSUpdateMetadata.self, from: metadataData)
        try metadata.validate(for: release)
        release.update = metadata
        if let index = release.assets.firstIndex(where: { $0.name == metadata.ipaName }) {
            var assets = release.assets
            let ipa = assets[index]
            assets[index] = AppRelease.Asset(id: ipa.id, name: ipa.name, size: ipa.size,
                                           browser_download_url: ipa.browser_download_url, digest: "sha256:" + metadata.sha256)
            release = AppRelease(id: release.id, tag_name: release.tag_name, name: release.name, body: release.body,
                                 published_at: release.published_at, draft: release.draft, prerelease: release.prerelease,
                                 assets: assets, update: metadata)
        }
        return release
    }

    // Browsing history must not download the manifest or inflate its check-count proxy.
    func latestTag() async throws -> String {
        do { return try await publishedLatest().tag_name }
        catch ReleaseError.response(let status) where status == 403 || status == 429 {
            let feedURL = AppRelease.repository.appendingPathComponent("releases.atom")
            let (data, _) = try await read(feedURL.absoluteString, allowGitHubWeb: true)
            guard let feed = String(data: data, encoding: .utf8),
                  let tag = Self.firstReleaseTag(in: feed) else { throw ReleaseError.missing }
            return tag
        }
    }

    private func publishedLatest() async throws -> AppRelease {
        for page in 1...20 {
            let result = try await history(page: page)
            if let release = result.releases.first(where: { $0.assets.contains(where: { $0.name == "ios-update.json" }) }) { return release }
            if !result.hasNext { break }
        }
        throw ReleaseError.missing
    }

    func history(page: Int) async throws -> Page {
        let (data, response) = try await read("https://api.github.com/repos/oooooohmygad/Axilane/releases?per_page=30&page=\(page)")
        let releases = try Self.decoder().decode([AppRelease].self, from: data).filter(\.isStable)
        return Page(releases: releases, hasNext: response.value(forHTTPHeaderField: "Link")?.contains("rel=\"next\"") == true)
    }

    private func read(_ address: String, allowGitHubWeb: Bool = false) async throws -> (Data, HTTPURLResponse) {
        guard let url = URL(string: address) else { throw ReleaseError.invalid }
        if !allowGitHubWeb, url.host?.lowercased() != "api.github.com" { throw ReleaseError.invalid }
        if allowGitHubWeb {
            // atom feed / 发布资产直链均走 github.com，不占匿名 API 额度。
            guard url.host?.lowercased() == "github.com", url.scheme?.lowercased() == "https" else { throw ReleaseError.invalid }
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Axilane-iOS", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse else { throw ReleaseError.invalid }
        if http.statusCode == 404 { throw ReleaseError.missing }
        guard http.statusCode == 200 else { throw ReleaseError.response(http.statusCode) }
        guard data.count < 4 * 1024 * 1024 else { throw ReleaseError.invalid }
        return (data, http)
    }

    /// Extract the newest release tag from GitHub's public releases.atom feed.
    private static func firstReleaseTag(in feed: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: #"href="https://github\.com/oooooohmygad/Axilane/releases/tag/((?:ios-)?v[0-9]+(?:\.[0-9]+){2}(?:\.[1-9][0-9]*)?)""#),
              let match = regex.firstMatch(in: feed, range: NSRange(feed.startIndex..., in: feed)),
              let range = Range(match.range(at: 1), in: feed) else { return nil }
        return String(feed[range])
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    static func verify(_ file: URL, asset: AppRelease.Asset) throws {
        guard asset.digest == nil || asset.sha256 != nil else { throw ReleaseError.invalid }
        let values = try file.resourceValues(forKeys: [.fileSizeKey])
        guard Int64(values.fileSize ?? 0) == asset.size else { throw ReleaseError.fileSize }
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var digest = SHA256()
        var first = true
        while let bytes = try handle.read(upToCount: 1024 * 1024), !bytes.isEmpty {
            if first {
                guard bytes.starts(with: [0x50, 0x4b, 0x03, 0x04]) else { throw ReleaseError.invalid }
                first = false
            }
            digest.update(data: bytes)
        }
        guard !first else { throw ReleaseError.invalid }
        if let expected = asset.sha256 {
            let actual = digest.finalize().map { String(format: "%02x", $0) }.joined()
            guard expected == actual else { throw ReleaseError.checksum }
        }
    }
}

struct AppUpdatePolicy {
    static let interval: TimeInterval = 24 * 60 * 60
    let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    private let prefix = "axilane.updates."

    func shouldCheck(now: TimeInterval = Date().timeIntervalSince1970) -> Bool {
        let retry = defaults.double(forKey: prefix + "retry")
        let checked = defaults.double(forKey: prefix + "checked")
        let snooze = defaults.double(forKey: prefix + "snooze")
        return now >= retry && now >= snooze && (now < checked || now - checked >= Self.interval)
    }
    func succeeded(now: TimeInterval = Date().timeIntervalSince1970) {
        defaults.set(now, forKey: prefix + "checked")
        defaults.removeObject(forKey: prefix + "retry")
    }
    func failed(now: TimeInterval = Date().timeIntervalSince1970) {
        defaults.set(now + 15 * 60, forKey: prefix + "retry")
    }
    static func isNewer(_ update: IOSUpdateMetadata, installedVersion: String, installedBuild: Int) -> Bool {
        guard let remote = ReleaseVersion(update.version), let local = ReleaseVersion(installedVersion) else { return false }
        return remote > local || (remote == local && update.build > installedBuild)
    }
    func shouldOffer(_ release: AppRelease, installedVersion: String, installedBuild: Int) -> Bool {
        guard let update = release.update else { return false }
        return Self.isNewer(update, installedVersion: installedVersion, installedBuild: installedBuild)
            && defaults.string(forKey: prefix + "ignoredRelease") != update.releaseTag
    }
    func snooze() { defaults.set(Date().timeIntervalSince1970 + Self.interval, forKey: prefix + "snooze") }
    func ignore(_ release: AppRelease) {
        if let tag = release.update?.releaseTag { defaults.set(tag, forKey: prefix + "ignoredRelease") }
    }
}
