# CarWithin 1.0.6 · 原生 CarPlay 测试版

此测试版基于 CarWithin 1.0.6 的最新定制工程，暂时移除了自定义高德 Web Key 配置、自定义搜索、静态地图、试验性路线跟踪及浏览器共享的 Web 算路逻辑。

## 保留内容

- iOS 原生 CarPlay 的高德地图搜索、候选路线选择和导航体验；原生能否显示骑行模式由高德 CarPlay App 决定。
- 极核 AE4i Pro+、春风、九号等已有输出适配及非触屏仪表的手机操作方式。
- 之前指定的 App Logo、启动动画和精简后的设置菜单。
- 黄金锂电 BMS、其他保护板、设备记忆及自动重连逻辑。
- 已迁移的性能优化和 Apple 系统风格公共页面调整。
- CarWithin.xcodeproj、工具脚本、测试及其他原有源码。

## Web Key 处理

本版本没有读取或清除之前已存储在 iOS Keychain 的 Web Key；原 App 中的 Key 有机会在同一签名身份、Bundle ID 和 Keychain 权限下保留，但这不构成保证。Web 服务功能已从本测试工程移除。

## MFi 资源

压缩包保留空目录 `App/BundledIdentity/`，不包括私钥或第三方 MFi 身份。不要公开分发私人认证文件。请仅在你有权使用该认证身份时按项目文档操作。使用现有工程时优先备份并保留你本地的认证资源。

## 编译

```sh
cd ~/Developer/XcodeProjects/CarWithin
bash build_ipa.sh
```

输出 `build/CarWithin-unsigned.ipa`。本环境无 Xcode，编译和真机测试需要在 Mac 上完成。

## 验证要点

1. 设置中不再显示“地图与导航”和 Web Key 配置。
2. 主页/全屏使用原生 CarPlay 视频，不显示 Web 自定义搜索和黑底静态路线图。
3. 原生高德搜索、选路、开始导航能否工作。
4. BMS、极核输出、手机操作及背景连接是否保持正常。
