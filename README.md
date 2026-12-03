<p align="center"><img src="Branding/Axilane/hero.svg" alt="Axilane Pulse product family" width="100%"></p>

# Axilane Pulse · 移动端

**Axilane iOS / Axilane Android** · 手机、仪表与车机互联。

连接手机与仪表，查看受支持 BMS 的电池数据，使用车把控制投屏。车型及功能支持范围以应用内选项为准。

[下载 iOS 版](https://github.com/oooooohmygad/Axilane/releases/latest) · [更新记录](CHANGELOG.md) · [品牌设计规范](Branding/Axilane/README.md)

## 产品家族

![移动端产品概念](Branding/Axilane/mobile.svg)

Axilane Connect 与 Axilane Auto 为品牌体系中的通信与车机产品定位；本仓库聚焦移动端，不代表独立车机产品已发布。

## 品牌视觉

![品牌标识与色彩](Branding/Axilane/identity.svg)

## 启动动画设计

![启动动画概念](Branding/Axilane/startup.svg)

以上为品牌概念宣传图，并非实际运行截图。

## 安装与开发

- iOS / iPadOS 16.0 及以上。下载 `Axilane-1.0.0.1.ipa`，使用自己的签名配置安装。覆盖安装请沿用原有签名与最终 Bundle ID；同版本重发需手动下载。
- 在 macOS / Xcode 上执行 `bash build_ipa.sh --public` 生成可发布的未签名 IPA。请勿把个人认证材料加入仓库或公开安装包。
- Android 客户端源码位于 [android](android/)。iOS IPA 不能安装到 Android 设备。
- 项目独立发布，按 [上游同步说明](AXILANE-SYNC.md) 维护。系统安装标识、配对记录及设备要求的协议字符串不随品牌变化。

## 来源与许可

本项目由原 MotoLink 迁移，基于 [CarWithin](https://github.com/xmz28/CarWithin)（xmz28 及贡献者）二次开发，初始上游基线为 v1.0.7。历史资料和版权声明保留原名。见 [AGPL-3.0 许可证](LICENSE)、[第三方声明](THIRD_PARTY_NOTICES.txt) 与 [上游原版说明](README.upstream.md)。
