# MotoLink iOS 更新协议

独立更新源：https://api.github.com/repos/oooooohmygad/MotoLink/releases/latest 。

`ios-update.json` schemaVersion=1，product=MotoLink，platform=ios；version 为三段版本号，build 为正整数，releaseTag 为 `v<version>-build<build>`。App 校验 tag、version、build、IPA 附件名、长度及 SHA-256。版本优先比较，再比较 Build。忽略版本按完整 tag 记录。仅接受正式 release，不自动安装。

使用 `python3 Tools/make_ios_update.py <ipa> --notes <notes.md> --output ios-update.json` 生成清单。本地 `publish_local.sh` 验证后创建草稿；人工确认后发布。原协议历史见 UPDATE-PROTOCOL.upstream.md。

清单生成只读取 IPA 元数据、校验 ZIP 并计算 SHA-256，不上传任何内容。公开发布可使用 `bash build_ipa.sh --public` 与 `bash publish_local.sh`（自动上传前保留私钥路径拦截），或在 Releases 页面手动上传有权公开分发的 IPA 与对应 ios-update.json。
