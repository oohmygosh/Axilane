# MotoLink

智能骑行互联系统 · 基于 [CarWithin](https://github.com/xmz28/CarWithin)（xmz28 及贡献者）的独立二次开发。

**MotoLink 1.0.0 Build 1** · 初始上游基线 CarWithin v1.0.7（`856a1a5b525b26794921da51444add167dba3bb7`）。

- CarPlay 投屏、黄金锂电与其他受支持的 BMS 读取、极核仪表适配、车把控制。
- 保留定制 Logo、启动动画、BMS 独立工作队列、视频内存上限、投屏退出同步。
- 黄金锂电通信曾在旧版本实机读取成功；本独立版尚未完成真机压力测试和 Xcode 编译。
- iOS 16.0+；保留原协议与原 Bundle ID，使用自己的合法签名配置。

## 下载及编译

[独立发布页面](https://github.com/oooooohmygad/MotoLink/releases)（首次发布前为空）。在 macOS/Xcode 上执行 `bash build_ipa.sh`，输出 `build/MotoLink-1.0.0-build1-unsigned.ipa`。IPA 需要自行合法签名安装。不要提交本机认证材料。默认构建在本地身份三件套完整时包含它们，缺失时生成无身份包；`bash build_ipa.sh --public` 明确排除身份。源码始终不跟踪 `App/BundledIdentity/`。公开 Release 仅分发有权公开的资源，自动发布草稿使用 `bash publish_local.sh`（需要 GitHub CLI 登录，拒绝已知私钥路径）。

## 开发与同步

`main` 为正式源码；`upstream-sync` 镜像上游 main；`integration/upstream-*` 为候选合并分支。每六小时检查一次，冲突不自动解决、正式分支不自动覆盖。详见 [MOTOLINK-SYNC.md](MOTOLINK-SYNC.md)。

## 致谢及许可证

保留 CarWithin 原作者及贡献者的全部版权与许可声明。项目遵循 [AGPL-3.0](LICENSE)，第三方代码见 [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt)。[上游历史说明](README.upstream.md) · [英文原版说明](README.en.md) · [统一更新记录（历次修复、优化、合并及测试）](CHANGELOG.md)。
