# MotoLink 同步与发布

首次初始化使用外层 `initialize_motolink.sh`：它从 CarWithin v1.0.7 的实际 Git 提交克隆完整历史，叠加本项目源码，原子推送 main 和 upstream-sync。默认拒绝任何非空目标仓库，不强推，不读取本机认证文件。上游独立 Android 目录保留但不参与 iOS 编译。原 TDSCarKit/CarWithin Xcode 工程已由 MotoLink 工程替代；上游文档和版权保留。

在 GitHub Settings → Actions → General 中允许 Actions 运行，并勾选 Allow GitHub Actions to create and approve pull requests。不要给 PR 构建配置签名私钥。默认分支 main，建议设置保护规则要求 Verify MotoLink iOS 通过及人工审核。自动同步每六小时/手动触发一次，镜像 upstream main 后尝试三方合并，冲突创建 issue，成功创建 integration/upstream-* PR。绝不自动合并 main。上游改动品牌目录会被当前 main 的品牌目录替换；其余共享代码需要审查。若上游修改受保护文件，验证任务会停止，确认保留定制行为后才可更新对应 SHA-256。不得为了通过测试盲目更新保护清单。自动 PR 的 CI 可能需要批准运行；也可手动运行验证工作流。上游 main 可能包含未发布代码，合并前检查正式版本与差异。

发布：调整 App/Info.plist 的 CFBundleShortVersionString、CWReleaseVersion（三段且相同）、CFBundleVersion 和 CHANGELOG.md 最新标题；同版本 Build 递增，升级版本 Build 从 1 起，重复编译不加号。上游基线单独记录 MotoLinkUpstreamVersion。本地构建后执行 `bash publish_local.sh` 创建 draft，确认实机和版本信息后手动发布。CI 仅验证，不发布或上传构建附件。Tag `v1.0.0-build1`、IPA、ios-update.json 使用同一版本和 Build。App 仅访问 MotoLink Releases，比较版本优先、Build 次之。旧 CarWithin App 不会自动切到本更新源；首次需手动安装 MotoLink，签名工具可能因同 Bundle ID、版本降级而要求处理，先备份数据。保留旧 Bundle ID 及协议、内部标识以尽量保持兼容，不能保证数据迁移。

保护检查仅能发现列出的文件变化，不保证所有行为不受上游影响。当前云端使用 macos-15，无法代替本机 Xcode 15/iOS 17.2 SDK 和真机压力测试；公开仓库定时执行可能延迟或停用，需留意 Actions 状态。

## 私有身份和本地发布

`App/BundledIdentity/` 全目录仅本机保留，Git 忽略所有文件及子目录。初始化脚本跳过该目录，安装本地 pre-commit/pre-push 钩子；后续克隆执行 `git config core.hooksPath .githooks`。CI 检查索引，镜像推送前检查上游历史及候选树。已跟踪的私有文件必须先从索引移除（不删除本机文件）；历史若已泄露应先撤销/轮换凭据，并另行清理历史。不要使用强制添加或绕过钩子。路径检查不保证发现改名、编码或嵌入其他文件的任意秘密。

默认 `bash build_ipa.sh` 在本地三件套完整时打入 IPA，不写入 Git 或 Xcode 项目；无身份时仍可构建。`--public` 明确排除身份，`--local-only` 生成独立私用 IPA。自动公开发布前仍检查已知身份路径，更新清单可独立本地生成。推荐先审核并提交源码、推送 main，再本地构建并 `bash publish_local.sh` 创建 GitHub Release 草稿和 SHA-256 更新清单，确认后手动公开发布。脚本无法独立证明 IPA 与该提交逐字节可重现；请确保在相同提交上构建。不得将私钥配置为 GitHub Actions Secrets 或上传到仓库/Release/构建附件。
