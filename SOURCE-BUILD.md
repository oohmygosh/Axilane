# 源码构建说明 / Build from source

当前完整源码对应 Axilane **1.0.0.1**。应用版本与构建号仅来自 `App/Info.plist`。推荐运行 `bash build_ipa.sh`，输出 `build/Axilane-1.0.0.1-unsigned.ipa`。后续修复仅递增 Build，并追加 CHANGELOG.md。系统标准版本为 1.0.0；上游基线为 CarWithin 1.0.7。

需要 Xcode，最低部署目标为 iOS/iPadOS 16.0。项目包含中英文界面资源、浏览器接收页、支持名单资源及完整第三方许可。请从同一版本的标签或源码附件构建，不混用其他版本的 Swift 文件和资源。

```sh
python3 Tools/generate_project.py
xcodebuild -project Axilane.xcodeproj -scheme Axilane \
  -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO \
  -derivedDataPath build/source
```

用于自己的设备时，在 Xcode 设置自己的开发团队与 Bundle ID 并签名。生成脚本保留本地开发团队，应用标识仅允许显式环境变量覆盖，也可用 `TDS_DEVELOPMENT_TEAM` 与 `TDS_BUNDLE_IDENTIFIER` 配置。源码的开发团队为空，不包含 Apple 签名材料。

源码不包含配件认证身份、私钥或证书。没有身份仍可编译，但实际本机 CarPlay 连接需要有效身份。默认 `bash build_ipa.sh` 在本地三件套完整时将其复制到 IPA 的应用根目录，全部不存在时生成无身份包；部分缺失则停止。`--public` 明确排除本地身份，`--local-only` 另生成私用文件名。本地身份目录不进入 Git、CI；公开 Release 不能保证 IPA 内资源的保密性。仅使用有权使用和分发的资源。

English: use the same source revision and bundled resources. Run the commands above for an unsigned arm64 Release build, or configure your own team and bundle identifier for device signing. Accessory credentials and Apple signing material are excluded. The project can compile without credentials, but a working CarPlay session requires a valid accessory identity. Local identity resources can be staged before running the generator; they must not be committed to a public repository.

The combined distribution is AGPL-3.0-only. See `LICENSE`, `THIRD_PARTY_NOTICES.txt`, `LICENSES`, `ThirdParty`, `App/KCP-LICENSE.txt` and `App/ANTBMS-LICENSE.txt`.

Public unsigned builds must specify PRODUCT_BUNDLE_IDENTIFIER=com.hanlinzhou.SameDeviceCarPlayPoC. The maintainer device build uses com.xmz28.SameDeviceCarPlayPoC independently; App/Info.plist remains the sole version source.


## Axilane identity and versions

Official iOS and Android identity: com.hanlinlin.axilane. A new identity is a separate installation, not an in-place update of old packages. Local build scripts read the current platform tag or recorded baseline; CI builds the next candidate version without allocating a tag. Official releases use the allocated platform version for package metadata, filename, display and update manifest. Upstream snapshots and historical migration records remain unchanged.
