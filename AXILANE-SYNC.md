# Axilane 同步与发布

完整上游源码保存在 `Upstream/CarWithin/`，`upstream-sync` 保留原始上游 Git 历史。禁止在上游镜像目录内直接开发 Axilane 功能。

新的自动同步每六小时运行，也支持手动运行。先独立存档当前定制差异，再同步完整上游源码树，再在隔离候选中自动组合。iOS 与 Android 构建、回归测试和安全检查全部通过后，才自动以非强推方式更新 main 的产品构建树。无需人工创建合并 PR。未能安全组合的重叠修改会生成报告，保留现有可用构建和最新上游镜像，不会丢弃任意一方代码。详见 [独立集成说明](Axilane/Integration/README.md)。

CarWithin 1.0.8 集成分支采用分批接入：原始上游镜像与 Axilane 覆盖层分别保存；当前合入该分支已准备的运行代码，并补齐 14 个车型入口。极核 AE5i 和钱江赛 450 未随候选分支接入产品，暂不启用。覆盖层仍相对上一次完整集成的基线记录差异，不能把镜像版本视为整个产品已完成升级。

版本仍由 Axilane 独立管理：修改 App/Info.plist 的 CWReleaseVersion、CFBundleShortVersionString、CFBundleVersion 和 CHANGELOG.md；同步仅更新成功集成的上游基线。自动同步不发布 IPA。现有发布工作流与本地发布入口保持独立。

原作者版权、AGPL 和第三方许可证保留。私有身份文件只能留在本机，不能添加进 Git、覆盖层、公开 IPA 或 Release。公开构建使用 `bash build_ipa.sh --public`，Git 路径检查不是任意秘密检测。完整的原定制源码保存在备份分支 `backup/axilane-custom-20261203`。
