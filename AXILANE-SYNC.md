# Axilane 同步与发布

完整上游源码保存在 `Upstream/CarWithin/`，`upstream-sync` 保留原始上游 Git 历史。禁止在上游镜像目录内直接开发 Axilane 功能。

自动同步仅更新完整上游源码镜像及其提交记录，不自动改写 Axilane 产品代码。新上游功能通过独立集成分支审查、增量接入、双平台构建及回归测试后，再通过 PR 合入 main。详见 [独立集成说明](Axilane/Integration/README.md)。

CarWithin 1.0.10 集成候选位于 `integration/carwithin-1.0.10`（PR #10）。采用增量接入方式保留 Axilane 自定义功能，并增加 Kove 450RR 视频源生命周期与专项回归测试。镜像版本与已验收的产品版本必须分别记录；历史覆盖层、对象及补丁属于迁移记录，不作为当前自动产品合并入口。候选尚未合入 main。

Axilane 版本由独立发布机制管理，iOS 与 Android 分别分配三段式版本号（例如 1.0.1）和递增构建号。应用内部版本、安装包名称、Release 标签及更新元数据须一致。自动镜像同步不创建正式 Release；正式构建通过独立发布工作流执行。

原作者版权、AGPL 和第三方许可证保留。私有身份文件只能留在本机，不能添加进 Git、覆盖层、公开 IPA 或 Release。公开构建使用 `bash build_ipa.sh --public`，Git 路径检查不是任意秘密检测。完整的原定制源码保存在备份分支 `backup/axilane-custom-20261203`。
