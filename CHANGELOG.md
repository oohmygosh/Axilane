# Axilane 更新记录

## [1.0.0]

- 采用三段式公开版本号，保留独立构建编号。

## [1.0.0.2]

- Axilane iOS independent platform build.

## [1.0.0.1]

- 更新 Axilane 图标、启动画面及双端界面：石墨底色、仪表青强调色和独立的 ML 标记。连接状态同时使用图形和文字，不依赖颜色辨认。
- 恢复可见的启动动画：ML 标记弹性淡入、文字随后上浮，完整展示约 1.45 秒；开启"减弱动画"时保留 0.85 秒静态画面；同时修正文字与图标重叠的布局问题。
- 应用名称、设置与项目说明统一为 Axilane。保留覆盖安装和既有配对需要的标识。
- 更新检查保留 GitHub 限流时的回退，下载定位到具体版本并校验附件。本次为同版本替换，旧版用户需手动覆盖安装。

---

### 首版开发记录（归档）

修复 GitHub 匿名 API 被限流（403/429）时「检查更新」失败的问题：API 受限时改用公开的 releases.atom 与发布资产直链获取版本信息与更新清单，不依赖 API 额度。保留原有严格校验。

独立项目初始化：以 CarWithin 1.0.7.1 Build 3 为基础，保留定制品牌资源、黄金锂电、性能及按键源码。独立 App 名称、Xcode 工程、IPA 名称及更新源，版本优先比较、同版本按 Build 比较。新增上游同步候选 PR、保护检查、构建与手动发布工作流。首次 Apple SDK 编译及实机验证待完成。

### 文档整理（不产生新 Build）

- `CHANGELOG.md` 是唯一持续追加的版本更新、修复、优化、上游合并及测试记录。当前包将 12 份定制报告、1 份上游发布说明及旧版凯越重复报告归入本文件，保留历史全文和原始测试输出。
- 保留 README、许可证、构建/同步/更新协议和现行车型技术说明；这些是长期参考资料，不是逐次 Build 报告。
- 修正归档中中文文档文件名编码，凯越较新的实车验收文档保留在 `docs/凯越仪表实验测试.md`。
- 本次仅整理文档及压缩包文件名，不改应用源码、配置、品牌资源、版本号或自动化工作流。未重新执行 Xcode 编译或真机测试。

### 本地身份隔离与公开发布保护（不新增应用 Build）

- 全目录忽略 `App/BundledIdentity/`，初始化跳过、提交及推送钩子和上游同步增加身份路径检查；本地文件不删除。
- Xcode 公共工程不再引用本地认证文件，默认公开构建无内置身份；显式 `--local-only` 私用包不得发布。
- 公开 IPA 和更新清单生成前检查身份路径；新增本地构建后的 Release 草稿脚本。云端 CI 使用公开构建模式，仅验证，不上传 IPA 或发布 Release；实际发布源改为本地构建。
- 功能 Swift 源码、品牌及黄金锂电不变。路径检查不是通用密钥检测；Apple SDK 构建、远端初始化和草稿发布未实测。

### 本地构建与源码同步进一步解耦（不新增 Build）

- 按用户要求恢复默认本地构建：三件套完整则复制到应用根目录；全部不存在则正常生成无身份 IPA；部分缺失报错。保留 `--public` 与 `--local-only`。
- Git 忽略、初始化跳过、提交/推送及同步检查仍严格保护本地身份目录。独立更新源及 Swift 逻辑不变。清单生成恢复独立的 ZIP、版本及 SHA-256 检查，不上传内容；自动公开发布保留私钥路径拦截。
- 公开 IPA 可被解压，发布者须确保附件内资源有权公开分发。未进行 Xcode 实际构建或远端上传。

### 本地认证目录占位修复（不新增 Build）

- 保留 `App/BundledIdentity/` 空目录，Git 仅允许提交空的 `.gitkeep` 占位文件；认证文件和子目录仍全部忽略。提交及历史检查验证占位文件为普通空文件，IPA 发布检查不变。
- 不修改 Swift 源码、构建方式或版本号。

### 版本规则

版本号四段：`上游主.上游次.上游修订.本仓库修订`。

- **上游发布新版本**：`1.0.0.1` → `1.0.1.1`，本仓库修订重置为 `1`。
- **本仓库小修复**：`1.0.0.1` → `1.0.0.2`，上游基线不变，末位 +1。
- `CWReleaseVersion` 与 `CFBundleVersion` 末位保持一致；`CFBundleShortVersionString` 取前三段（iOS 要求三段式）。
- Git tag 直接使用版本号 `v1.0.0.1`；Release 标题 `Axilane 1.0.0.1`，正文首行 `# Axilane 1.0.0.1`，附件名 `Axilane-1.0.0.1.ipa`。
- 每次发布只在本文件顶部追加 `## [版本]` 条目，记载日期、上游基线、改动、测试结果及限制。同一源码重复编译不递增版本。旧记录不得删除。

---

# CarWithin 自定义版本更新记录

本文件按版本倒序追加，保留历史记录。原上游发布记录和既有专项说明已集中归档于本文件下部；历史验证范围不改写为当前实机结论。

## [1.0.7.1] — Build 3

日期：2026-12-02。基线：已实机读取黄金锂电的原发布 Build 26（按新规则为 Build 2）。BMS CoreBluetooth、扫描、协议解析、定时器和重连工作移至独立串行队列；UI 值读取与通知分离，刷新合并至 500ms。保持板型识别及黄金锂电收发逻辑。极核视频及共享画布增加缓冲池上限、最新卡片合并、编解码临时对象释放；现代极核 PXC 终止时联动停止投屏、保留 BMS。媒体键回调显式进入主 actor，增加原始事件/映射/HID 日志并避免直接关闭共享音频会话。尚无 AE4i Pro+ 原生按键载荷证据，未猜测映射。保留原 Logo 与启动动画。版本升级后 Build 从 1 起算，重复编译不递增。6 项并行合并与按键纯 Swift smoke 通过，Swift 5 语法、版本与原 6.2 协议检查通过。BMS 核心协议文件未改；历史 109 项未重跑。详细见 BUILD3-STABILITY.md（见本文件历史归档）。未进行 Apple SDK 完整编译或实车压力测试。

## [1.0.7.1] — Build 2

原发布编号 Build 26（按新规则归档为 Build 2）。日期：2026-12-02。基线：Build 25。针对用户 Xcode iPhoneOS17.2.sdk / Swift 5 构建日志，移除 NinebotVehicleConnection 两个协议遵循声明上的 Swift 6 专属 @preconcurrency 修饰符（SE-0423）；保留 @MainActor、CBCentralManager 的 .main 队列、所有委托方法体和车辆通信逻辑。工程仍使用 Swift 5、iOS 16.0 最低部署版本。Logo、图标、启动动画、BMS 扫描及黄金锂电通信逻辑未改。版本固定 1.0.7.1，Build 26。当前仅做 Linux Swift 语法、源码差异、版本及压缩包检查，未在 Xcode 15/iOS 17.2 SDK 完整编译，不能排除后续其他 SDK 兼容错误。Build 25 的 109 项回归为历史测试记录。

## [1.0.7.1] — Build 1

原发布编号 Build 25（按新规则归档为 Build 1）。日期：2026-12-02。基线：用户本地 Build 24；三方合并原版 1.0.7 / Build 19 的 iOS 源码变更，保留本地品牌、启动动画、设备选择和原有定制功能。版本标准字段 1.0.7，自定义 1.0.7.1，继续整数 Build 25。新增电岭、小哈，黄金锂电 FF04 只读恢复。黄金锂电根据 Build 4 日志中一次有效 DD03 响应实现：辅助 00400003 开关开，FF01 订阅一次，遇 ATT 0x0A 仍通过 FF02 发送只读请求，按实际 FF01 有效帧确认。省略失败的主动读取及额外描述符诊断；尚未确认辅助服务是成功的必要条件或真机稳定性。扫描沿用上游已支持名称、广播及通用串口候选规则，不展示任意有名称设备。Android 是上游独立工程，不并入 iOS 工程。保留合法本地身份导入方式，不随包分发本地认证文件。109 项可移植 BMS 回归通过（临时 Linux/OpenSSL 适配，未改发行源码）；Swift 语法、项目结构、版本及旧车型检查通过。未进行 Xcode 或真机验证。详见 MERGE-1.0.7.md（见本文件历史归档）。

## [1.0.6.1] — Build 24

日期：2026-12-01。黄金锂电专项连接及解析从主工程移出，独立 HuangjinBLE 工具保留 Build 23 通信流程。主工程恢复点击设备后弹出六类板型，取消外层选择。旧不支持板型绑定不再自动连接；保留其他板型、投屏和历史记录。陆行协议中的厂商名称映射保留（不是黄金锂电驱动）。剩余 70 项 BMS 协议测试、Swift 语法、版本、项目结构和原车型完整性检查通过。未进行 Xcode/真机测试。详见 BMS-SPLIT-BUILD24.md（见本文件历史归档）。

## [1.0.6.1] — Build 23

日期：2026-12-01。基线：Build 22。实机 iPhone 16 Pro Max / iOS 27.2.1 日志显示 FF04、FF01、FF02、2902 可见，六次 Notify 均返回 ATT 0x0A。

- 首次 0x0A 后等待描述符发现回调，若 FF01 支持 Read，则自动基线读取并尝试主动读取，不再重复相同订阅操作。仅发送 DD03/DD04，只使用公开 CoreBluetooth API，不写 CCCD。
- 主动读取逐次等待回调，限定请求窗口；拒绝与上一快照相同的值、残缺帧、错误命令和校验错误。独立读取不拼接。板端是否支持完整主动读取仍待验证，无法保证快照绝对实时。
- 标准 Notify 成功时沿用原流程；其他 BMS、投屏、签名和界面不改。版本固定 1.0.6.1，Build 23。
- 验证：75 项可移植 BMS 单元测试通过（含新增主动读取完整帧、错命令、残帧和校验错误测试），修改文件 Swift 语法检查、版本校验、构建脚本语法检查通过。未进行 Xcode 构建、实体 BLE 测试或实际 IPA 签名。系统或固件的根因尚未确定。

## [1.0.6.1] — Build 22

- 版本管理调整：按用户最新要求固定 1.0.6.1，Build 22；历史 Build 20/21 的版本记录原样保留。完整源码以用户上传工程叠加 BLE 修复打包，排除旧构建产物、缓存及本地认证材料。

日期：2026-12-01。基线：用户上传的 CarWithin 1.0.6.3（Build 21）；对照 BLE-MULTIBRAND Android、iOS 实现及随附黄金锂电实测协议。

- FF04/FF00 特征发现串行化，限定 FF01/FF02；首次直接使用 CoreBluetooth setNotifyValue，不再同时启动描述符发现和通知订阅。首次失败后才单独发现 FF01 描述符，等待回调后进行有限重试；若回调超时，断开本轮连接，不叠加 GATT 操作。
- 输出服务、特征、ATT 错误域/十六进制错误码、描述符发现结果和前 8 个接收分片的有限诊断日志。保持订阅确认前不发送命令，FF02 仅 Write Without Response，DD03/DD04 及解析器不改。没有改动其他保护板、投屏或签名逻辑。
- 已确认 Android 和 iOS 请求字节一致。`CBATTErrorDomain:10` 指 ATT Attribute Not Found；尚无实机 ATT 抓包，无法确定 CCCD 缺失、缓存或固件兼容性。描述符诊断不是绕过 CCCD，也不直接写 2902。原始文档记录的实机成功不等于当前 iPhone 已验证成功。
- 验证：完整工程重新运行 74 项 BMS 协议测试全部通过，修改文件 Swift 语法、原车型协议完整性、版本校验和 Bash 语法检查通过。见本文件补充历史 ATT 专项报告；未进行 Xcode 构建、iPhone 实机订阅或 IPA 签名。

## [1.0.6.3] — Build 21

日期：2026-12-01。基线：CarWithin 1.0.6.2（Build 20）。

- 黄金锂电订阅改为对齐已读取成功的 Android 实现：服务/特征发现回调结束后等待 350 ms 才第一次启用 FF01；失败时保留同一条连接和同一个 FF01，分别间隔约 1.8 s、2.7 s 重试，共 3 次，不再重新发现 GATT。订阅确认后再等 180 ms 才发 DD03。仅用于诊断地发现一次 FF01 描述符，CCCD 仍由 CoreBluetooth 在 `setNotifyValue` 内写入。
- 仍保持：订阅未确认绝不发送 DD03/DD04；三次失败后按原有两轮首读策略暂停并显示 `CBATTErrorDomain:10` 原文；连接/订阅/首读期间屏蔽重复手动重试；取消时撤销待执行的订阅任务。
- 验证范围：8 个 macOS 蓝牙状态机场景（含文档真实分片）与协议回归；**尚未**在这块保护板和这台 iPhone 上实机验证 `0x0A` 是否因此消失。Android 参考实现本身也没有留下成功会话原始日志，不能据此宣称根因已定位。

## [1.0.6.2] — Build 20

日期：2026-12-01。基线：本机 CarWithin 1.0.6.1 工程。

- 黄金锂电：针对真机 `FF04/FF01` 在订阅时返回 ATT `0x0A`。先发现 FF01 描述符，再由 CoreBluetooth 启用通知；遇到 `0x0A` 仅在该连接内重做一次 GATT 发现和订阅。保留 FF04 优先、FF00 兼容，保留系统错误码和描述符日志。iOS 没有公开接口可清空 GATT 缓存或绕过 CCCD。
- 连接、订阅及首批读数等待期间屏蔽重复手动重试。取消后等待旧连接回调，服务特征回调只接受本轮请求的服务。订阅成功前不发送读取命令；仍只发送 DD03/DD04，不改板端参数或校验。
- 验证范围：本地 BMS 模拟、协议回归与 Xcode 构建；当前保护板是否接受新的订阅流程尚未真机验证。本次未定位投屏并行闪退的根因。

## [1.0.6.1] — Build 19

日期：2026-11-28。基线：`CarWithin-1.0.6-StartupAnimationFix.zip`（上游版本 1.0.6 / Build 18）。

### 本次修改
- 新增 `CWReleaseVersion` 四段式自定义版本；iOS 标准版本保留 1.0.6，整数构建号升级至 19。
- 首页、关于页、更新详情中的本机版本展示采用自定义版本号。官方更新协议仍使用标准版本和整数构建号；没有变更官方发布标签格式。
- 构建脚本自动读取版本号，验证最新更新记录及编译后 Info.plist，输出 `build/CarWithin-1.0.6.1-unsigned.ipa`，不再写入无版本号的文件名。

### 纳入当前基线的既往修复
- 移除独立导航试验、地图 SDK 与相关资源；保留 CarPlay、车型协议及 BMS 功能。
- 视频参数集内存生命周期、队列积压、画面恢复及主线程日志等防御性修改；详见 [STABILITY-RECOVERY.md（已归档）](#历史专项报告与测试原始记录) 和 [STABILITY-BMS-RELEASE.md（已归档）](#历史专项报告与测试原始记录)。
- 黄金锂电连接与读取时序、有限重试、真实数据解析和逐串电压/NTC 展示；保护板仅选择一次。
- 删除安全启动提示及其自动暂停连接行为；自动码率显示实际目标；详见 [SETTINGS-SIMPLIFICATION.md（已归档）](#历史专项报告与测试原始记录)。
- 保留新版品牌标识；冷启动动画改为场景进入前台后播放，约 2.04 秒；详见 [STARTUP-ANIMATION-FIX.md（已归档）](#历史专项报告与测试原始记录)。

### 验证与限制
- 本次版本字段、更新记录、构建脚本和修改 Swift 文件的语法检查在 Linux 执行。未生成实际 IPA，未进行 Xcode 编译或 iPhone 实机测试。
- 黄金锂电实体连接、长时间投屏、闪退根因和实际动画显示仍需实机验证；旧说明中的测试仅代表当时范围。
- 系统设置及签名工具可能显示 iOS 标准版本 1.0.6 / Build 19；App 内显示 1.0.6.1。官方自动更新仍按整数 build 比较，官方更新可能覆盖自定义版，请勿把官方 release 当作本定制版的升级渠道。

## 历史发布规则（CarWithin 阶段，已被 Axilane 规则替代）

本次上游升级后固定 `CWReleaseVersion` 为 1.0.7.1、`CFBundleShortVersionString` 为 1.0.7；每次正式修复仅递增 `CFBundleVersion` 整数，并在本文件顶部追加同版本、不同 Build 的记录（如 `## [1.0.6.1] — Build 23`）。保留旧记录，记载日期、基线、问题、修改、测试与限制。重复编译相同源码不自动递增 Build。构建校验最新记录与 Info.plist 一致，允许同版本多个 Build，同一版本内 Build 必须严格递增，新版本从 1 起算；IPA 文件名包含版本和 Build，避免不同修订互相覆盖。仅在用户明确要求时变更版本号。


---

## 历史专项报告与测试原始记录

以下材料按原所属版本归档，保留当时的限制和历史文件名；报告中提及的其他已归档文件均指本节对应标题，而非独立文件。旧的实现、建议或测试结果不代表当前 Axilane 状态。

### 1.0.7.1 / Build 3

#### BUILD3-STABILITY.md

<details>
<summary>展开历史说明全文</summary>

#### CarWithin 1.0.7.1 / Build 3 — 并行稳定性、极核退出和按键

基线：用户确认已经实机成功读取黄金锂电的 1.0.7.1 原发布 Build 26（新编号 Build 2）。未重做协议、未修改扫描识别规则、Logo、App 图标、启动动画或原始 6.2 协议快照。

##### 实际改动
- `ANTBMSClient.swift`：CoreBluetooth、特征对象、协议解析、轮询（原 250ms tick）、扫描超时和重连工作迁移至独立串行 utility 队列。主线程仅持有一致的值快照，250ms 合并投递；手动选择/确认等需要同步结果的命令在工作队列执行后返回快照。UI 刷新合并至 500ms；未改变板型匹配、读写白名单或黄金锂电双通道初始化。原始黄金锂电 HEX 日志保留初始 24 条，随后每 15s 取 1s 样本；状态及错误日志不按该规则过滤。
- `LatestWork`：投屏卡片及 BMS 快照只保留最新待处理值；现代极核和九号各自合并卡片更新。本机预览待交付帧上限 12→6；现代极核转码输入队列上限 6→4、另加 8 MiB 压缩输入字节上限。沿用关键帧恢复逻辑。缩放 BGRA 池最多 4 个缓冲，不再绕过池分配；现代极核/九号池忙不重建编码器。现代极核编码/解码和拉帧操作释放临时对象，内存警告清理现代极核缩放池与 CI 缓存、非 PiP 本机预览。日志磁盘待写任务最多 128 个，积压时记录被合并数量。以上不是整个 App 内存的硬上限。
- `ZeehoOutput`：现代极核 TCP/PXC 会话真正结束或现有拉帧超时（5s）时，单独回调主界面停止投屏并释放会话资源；BMS 继续独立连接。用户主动停止旧会话不触发新终止事件。不自动猜测未观察到的退出指令，也不能检测仍持续正常拉帧的仪表本地 UI 退出。
- 按键：AVRCP 事件显式切换主 actor，记录 Now Playing 音频路由、原始事件、手势映射和 HID 转发；要求实际可用事件通道；修复长按重复 begin 触发多次动作。停止捕获时走共享音频空闲判断，不直接关闭其他正在工作的音频会话。PXC 未知输入记录 TCP 通道、token、单调时间和最多 96 字节原始载荷，并限制高频诊断。没有 AE4i Pro+ 实际按键原始帧，未伪造反控映射，也不能保证车机本地 Back 可被手机拦截。

##### 版本
- 固定 CWReleaseVersion=1.0.7.1、CFBundleShortVersionString=1.0.7、CFBundleVersion=3。历史 Build 25/26 对应归档 Build 1/2，原记录保留。校验脚本在同一版本内检查递增，跨版本允许重置。重复构建不加号。

##### 验证
- `bash Tools/test_concurrency_handlebar.sh`：6 项纯 Swift 检查（最新值、空卡片、单击、双击、长按重复、复位）。Linux 上仅将 autoreleasepool 替换为空包装以测试逻辑，Apple 图像缓冲及蓝牙运行行为未测试。
- Swift 5 模式全量 App/Sources 顶层 Swift 语法解析通过；LocalDiagnosticLog Swift 类型检查通过；`check_release.py` 与 `verify_legacy62.py` 通过。
- BMS 核心协议文件、品牌资源、启动动画、旧协议快照与 Build 26 逐字节一致。上次 BMS 109 项协议回归是历史记录，本次未重新执行；本次修改了 BLE 调度，必须真机验证。
- 未在 Apple SDK/Xcode 15 完整编译；没有 .ips 或 JetsamEvent，不能确认上一次闪退原因，也未测量真实内存或帧率。

##### 真机最小验证
1. 现有已记住的黄金锂电读取正常后启动 AE4i Pro+ 投屏；正常骑行前停车验证，观察数据及投屏至少数分钟。
2. 车机退出投屏，确认手机也停止，BMS 继续显示实时数据。
3. 开启原有媒体键控制，停车逐个按上一曲、下一曲、确认、Back；导出诊断日志。`[按键] AVRCP 原始事件` / `[按键] 手势映射` / `[按键] HID 转发` / `[输入诊断]` / `[投屏退出]` 可区分收到事件、映射、HID 和原生 PXC。若系统再次终止，补充 iOS CarWithin 或 JetsamEvent 的对应时间 .ips。

</details>

#### BUILD3-CONCURRENCY-TESTS.txt

<details>
<summary>展开原始测试输出</summary>

```text
PASS latest-only delivery: 10,000 queued submissions -> one newest value
PASS nil overlay removal delivered
PASS forward single tap
PASS backward double tap -> CarPlay back, no extra single
PASS repeated hold-began does not create a second long action
PASS session reset cancels pending gesture
```

</details>

### 1.0.7.1 / Build 1（原 Build 25）

#### MERGE-1.0.7.md

<details>
<summary>展开历史说明全文</summary>

#### CarWithin 1.0.7.1 / Build 25 合并说明

##### 基线和范围

- 本地基线：CarWithin(20261201-172641).zip（自定义 Build 24）。上游：CarWithin-1.0.7-source.tar.gz（标准 1.0.7 / Build 19）。以历史上游 1.0.6 为三方合并基准，保留本地新增的文件和定制逻辑。合并 iOS 功能，不包含上游独立 Android 工程。
- 合并电岭 DL-BMS、本地握手和小哈广播电量，BMS 卡片样式、剩余/总容量、画面边距，九号 4.3 配对/唤醒，凯越 625X、本田 NS150LA/NS125LA ABS、张雪 500RR 25/26 实验预设及上游画中画修复。原车型持久化编号 0–26 保留。
- Logo、App 图标、BrandMark、Branding 全目录、StartupAnimation.swift 与本地 ZIP 逐字节一致。保留本地手把按键和单次设备后选板型流程；上游 BMS 卡片样式及新增设置按功能合入，不重新设计主界面。没有恢复独立导航实验。
- 保留原始 Bundle ID、构建脚本及历史 CHANGELOG；本次选择自定义 1.0.7.1、iOS 1.0.7、整数 Build 25。旧 Build 文档为历史记录。上游发布记录独立保留。

##### 黄金锂电

真实 iOS 日志（北京时间 2026-12-01 23:05:04）：DD03 发送后约 62 ms 收到 20+20+12 字节响应，校验 F909。实际连接之前已经完成辅助 00400003 Notify 开→关→开；FF01 Notify 返回 ATT 0x0A；期间还做过若干读取诊断。无法从单次记录确定辅助通道作用及成功所需时间。

新实现：扫描候选名称 03HJ/HJEB/黄金锂电或 FF04 广播。仅发现 FF04 和辅助 UART 的目标特征，不读取 180A、FF01、FF02、2902；辅助 Notify 开→关→开后一次 FF01 Notify，0x0A 不作为中止条件，保留连接并发送 DD03，按实际响应校验确认通信；不向 00400002 写入。FF02 无响应写入只允许 DD03、DD04；FF01 回调不以 isNotifying 为接收前提，匹配当前对象及待完成命令，完整校验后才发布读数。首次 DD03 无响应则停止本次会话，不反复订阅重连。DD04 校验后在下一次 DD03 合并单体数据。未验证充放电电流方向，保留原始符号，不提供未确认的功率。

扫描继承上游规则：前台接收 BLE 广播后只展示可识别 BMS、已选设备、原版已知串口服务候选（例如 FFE0）。不会将全部附近有名称的 BLE 设备列入。名称和 UUID 只是板型提示，不代表真实协议验证；点击设备选择板型，读取有效数据后确认保存。小哈仅广播读取。

##### 验证

- Linux 可移植测试 109 项全部通过，含真实 iOS DD03 分片、历史 DD04、错误帧、只读白名单及首读超时。测试使用临时副本，把 Apple CommonCrypto 桥接替换为 OpenSSL AES、移除 Linux 无 CoreGraphics 模块的两个 import（Foundation 提供基础几何类型）。发行源码仍使用原版 CommonCrypto/CoreGraphics，没有把临时适配器写入工程。原始 Apple 专用测试脚本在 Linux 直接运行受限于 CommonCrypto。测试日志见 BUILD25-BMS-TESTS.txt。
- Swift 语法解析、版本/变更记录、Bash 语法、项目源文件引用和 Legacy62/历史车型 ID 检查通过。未执行 Xcode iOS 编译、签名、投屏实车或新兼容流程真机通信。一次历史 DD03 成功不等于此版本已实现稳定读取。
- 发布 ZIP 不包含原机认证材料、缓存或旧 IPA。原始 ZIP 未改动；如需内置身份，请从自己的合法本地备份保留 App/BundledIdentity 现有配置，或按原应用的导入方式配置。运行 bash build_ipa.sh 可重新生成项目并打包。

</details>

#### docs/upstream-1.0.7-release-notes.md

<details>
<summary>展开历史说明全文</summary>

- 修复凯越 625X 仪表投屏握手。一台实车已确认出画。
- 九号 4.3 寸支持蓝牙配对与自动唤醒。收到有效仪表心跳才发送画面，失联后自动停发。
- 新增「设置 → 画面 → CarPlay 显示区域」，可为不同输出单独设置显示边距。
- 新增本田 NS150LA、NS125LA ABS 5 寸 TFT 和张雪 500RR 25／26 款实验预设。
- BMS 卡片新增大字、拖动布局和剩余／总容量显示，新增电岭只读与小哈广播电量。
- 修复画中画关闭后有时无法重新开启的问题。

本田两项已有贡献者实车出画记录。九号长时间黑屏、张雪不同年款及新 BMS 设备仍需对应硬件复测。

</details>

#### BUILD25-BMS-TESTS.txt

<details>
<summary>展开原始测试输出</summary>

```text
Building for debugging...
[0/15] Write sources
[2/15] Compiling CTDSCarKitCrypto DLSecp256k1.c
[3/15] Compiling CTDSCarKitCrypto TDSCarKitCrypto.c
[4/15] Write swift-version--1BA0962812E73E12.txt
[6/29] Emitting module TDSCarKitCore
[7/32] Compiling TDSCarKitCore BMSXiaohaAdvertisement.swift
[8/32] Compiling TDSCarKitCore BMSYanYang.swift
[9/32] Compiling TDSCarKitCore Localization.swift
[10/32] Compiling TDSCarKitCore BMSFieldCapabilities.swift
[11/32] Compiling TDSCarKitCore BMSHuangjin.swift
[12/32] Compiling TDSCarKitCore BMSJBDJK.swift
[13/32] Compiling TDSCarKitCore ANTBMSCardConfiguration.swift
[14/32] Compiling TDSCarKitCore ANTBMSProtocol.swift
[15/32] Compiling TDSCarKitCore ANTBMSRideRecords.swift
[16/32] Compiling TDSCarKitCore ANTBMSSessionStatistics.swift
[17/32] Compiling TDSCarKitCore BMSLanbao.swift
[18/32] Compiling TDSCarKitCore BMSLuXing.swift
[19/32] Compiling TDSCarKitCore BMSReadOnlyProtocol.swift
[20/32] Compiling TDSCarKitCore BMSDL.swift
[21/32] Compiling TDSCarKitCore BMSExperience.swift
[22/32] Compiling TDSCarKitCore BMSFamily.swift
[23/33] Wrapping AST for TDSCarKitCore for debugging
[25/43] Emitting module TDSCarKitCoreTests
[26/45] Compiling TDSCarKitCoreTests ANTBMSSessionStatisticsTests.swift
[27/45] Compiling TDSCarKitCoreTests BMSCapacityTests.swift
[28/45] Compiling TDSCarKitCoreTests HuangjinTests.swift
[29/45] Compiling TDSCarKitCoreTests MultibrandBMSTests.swift
[30/45] Compiling TDSCarKitCoreTests ANTBMSCardConfigurationTests.swift
[31/45] Compiling TDSCarKitCoreTests ANTBMSProtocolTests.swift
[32/45] Compiling TDSCarKitCoreTests ANTBMSRideRecordTests.swift
[33/45] Compiling TDSCarKitCoreTests BMSRecordingCoverageTests.swift
[34/45] Compiling TDSCarKitCoreTests BMSXiaohaTests.swift
[35/45] Compiling TDSCarKitCoreTests BMSDLTests.swift
[36/45] Compiling TDSCarKitCoreTests BMSLuXingTests.swift
[37/46] /tmp/carwithin-bms-tests.kYVp8x/.build/x86_64-unknown-linux-gnu/debug/ANTBMSProtocolValidationPackageDiscoveredTests.derived/all-discovered-tests.swift
[38/46] Write sources
[39/46] Wrapping AST for TDSCarKitCoreTests for debugging
[41/49] Compiling ANTBMSProtocolValidationPackageDiscoveredTests TDSCarKitCoreTests.swift
[42/49] Emitting module ANTBMSProtocolValidationPackageDiscoveredTests
[43/49] Compiling ANTBMSProtocolValidationPackageDiscoveredTests all-discovered-tests.swift
[44/50] /tmp/carwithin-bms-tests.kYVp8x/.build/x86_64-unknown-linux-gnu/debug/ANTBMSProtocolValidationPackageTests.derived/runner.swift
[45/50] Write sources
[46/50] Wrapping AST for ANTBMSProtocolValidationPackageDiscoveredTests for debugging
[48/52] Emitting module ANTBMSProtocolValidationPackageTests
[49/52] Compiling ANTBMSProtocolValidationPackageTests runner.swift
[50/53] Wrapping AST for ANTBMSProtocolValidationPackageTests for debugging
[51/53] Write Objects.LinkFileList
[52/53] Linking ANTBMSProtocolValidationPackageTests.xctest
Build complete! (17.03s)
Test Suite 'All tests' started at 2026-12-01 17:37:54.922
Test Suite 'debug.xctest' started at 2026-12-01 17:37:54.922
Test Suite 'ANTBMSCardConfigurationTests' started at 2026-12-01 17:37:54.922
Test Case 'ANTBMSCardConfigurationTests.testCapacityFieldShowsRemainingOverTotalAndNeverFakesMissingValues' started at 2026-12-01 17:37:54.922
Test Case 'ANTBMSCardConfigurationTests.testCapacityFieldShowsRemainingOverTotalAndNeverFakesMissingValues' passed (0.001 seconds)
Test Case 'ANTBMSCardConfigurationTests.testCapacityFieldsPreserveRealZeroAndExplicitMissingAvailability' started at 2026-12-01 17:37:54.924
Test Case 'ANTBMSCardConfigurationTests.testCapacityFieldsPreserveRealZeroAndExplicitMissingAvailability' passed (0.101 seconds)
Test Case 'ANTBMSCardConfigurationTests.testCompactCardPreservesExistingFields' started at 2026-12-01 17:37:55.025
Test Case 'ANTBMSCardConfigurationTests.testCompactCardPreservesExistingFields' passed (0.001 seconds)
Test Case 'ANTBMSCardConfigurationTests.testCustomOrderIsRenderedAndSurvivesTogglingAndRestoring' started at 2026-12-01 17:37:55.026
Test Case 'ANTBMSCardConfigurationTests.testCustomOrderIsRenderedAndSurvivesTogglingAndRestoring' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testCustomPositionClampsAndCornerSelectionResetsIt' started at 2026-12-01 17:37:55.027
Test Case 'ANTBMSCardConfigurationTests.testCustomPositionClampsAndCornerSelectionResetsIt' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testExistingPositionsAndBackgroundSurviveUpgrade' started at 2026-12-01 17:37:55.027
Test Case 'ANTBMSCardConfigurationTests.testExistingPositionsAndBackgroundSurviveUpgrade' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testExistingUsersKeepAllMetricsInTwoLines' started at 2026-12-01 17:37:55.027
Test Case 'ANTBMSCardConfigurationTests.testExistingUsersKeepAllMetricsInTwoLines' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testLastMetricCannotBeHiddenAndSelectionCanBeSavedAndRestored' started at 2026-12-01 17:37:55.028
Test Case 'ANTBMSCardConfigurationTests.testLastMetricCannotBeHiddenAndSelectionCanBeSavedAndRestored' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testLegacySixFieldPreferencesRemainUnchanged' started at 2026-12-01 17:37:55.028
Test Case 'ANTBMSCardConfigurationTests.testLegacySixFieldPreferencesRemainUnchanged' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testMissingSensorsAreUnknownAndAlarmSurvivesFieldSelection' started at 2026-12-01 17:37:55.028
Test Case 'ANTBMSCardConfigurationTests.testMissingSensorsAreUnknownAndAlarmSurvivesFieldSelection' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testNewPreferencesPreserveLegacyDefaultsAndInvalidValues' started at 2026-12-01 17:37:55.028
Test Case 'ANTBMSCardConfigurationTests.testNewPreferencesPreserveLegacyDefaultsAndInvalidValues' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testNormalizedTravelRemainsStableAcrossResolutions' started at 2026-12-01 17:37:55.029
Test Case 'ANTBMSCardConfigurationTests.testNormalizedTravelRemainsStableAcrossResolutions' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testPlacementStaysInsideEveryCanvasWithTallCardsAndPortraitOutput' started at 2026-12-01 17:37:55.029
Test Case 'ANTBMSCardConfigurationTests.testPlacementStaysInsideEveryCanvasWithTallCardsAndPortraitOutput' passed (0.001 seconds)
Test Case 'ANTBMSCardConfigurationTests.testProminentFieldsCanBeReorderedWithoutLosingPlacement' started at 2026-12-01 17:37:55.030
Test Case 'ANTBMSCardConfigurationTests.testProminentFieldsCanBeReorderedWithoutLosingPlacement' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testSavedFieldsNormalizeDuplicatesAndUnknownValues' started at 2026-12-01 17:37:55.030
Test Case 'ANTBMSCardConfigurationTests.testSavedFieldsNormalizeDuplicatesAndUnknownValues' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testScenesAreExplicitStableAndKeepPlacementAndAppearance' started at 2026-12-01 17:37:55.031
Test Case 'ANTBMSCardConfigurationTests.testScenesAreExplicitStableAndKeepPlacementAndAppearance' passed (0.001 seconds)
Test Suite 'ANTBMSCardConfigurationTests' passed at 2026-12-01 17:37:55.031
	 Executed 16 tests, with 0 failures (0 unexpected) in 0.109 (0.109) seconds
Test Suite 'ANTBMSProtocolTests' started at 2026-12-01 17:37:55.031
Test Case 'ANTBMSProtocolTests.testCorruptCRCNoiseAndConcatenatedFramesResynchronize' started at 2026-12-01 17:37:55.031
Test Case 'ANTBMSProtocolTests.testCorruptCRCNoiseAndConcatenatedFramesResynchronize' passed (0.001 seconds)
Test Case 'ANTBMSProtocolTests.testEveryPossibleBLEFragmentBoundary' started at 2026-12-01 17:37:55.033
Test Case 'ANTBMSProtocolTests.testEveryPossibleBLEFragmentBoundary' passed (0.06 seconds)
Test Case 'ANTBMSProtocolTests.testInvalidSOCAndShortLayoutDoNotPublishReadings' started at 2026-12-01 17:37:55.092
Test Case 'ANTBMSProtocolTests.testInvalidSOCAndShortLayoutDoNotPublishReadings' passed (0.001 seconds)
Test Case 'ANTBMSProtocolTests.testNoiseBufferIsBounded' started at 2026-12-01 17:37:55.094
Test Case 'ANTBMSProtocolTests.testNoiseBufferIsBounded' passed (0.002 seconds)
Test Case 'ANTBMSProtocolTests.testOperatingStateBitsDoNotBecomeBatteryAlarms' started at 2026-12-01 17:37:55.096
Test Case 'ANTBMSProtocolTests.testOperatingStateBitsDoNotBecomeBatteryAlarms' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testQueryMatchesRecordedReadOnlyCommand' started at 2026-12-01 17:37:55.096
Test Case 'ANTBMSProtocolTests.testQueryMatchesRecordedReadOnlyCommand' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testRecordedFrameMatchesUpstreamDeviceReadings' started at 2026-12-01 17:37:55.096
Test Case 'ANTBMSProtocolTests.testRecordedFrameMatchesUpstreamDeviceReadings' passed (0.001 seconds)
Test Case 'ANTBMSProtocolTests.testSampleFreshnessUsesMonotonicAgeAndRejectsClockReversal' started at 2026-12-01 17:37:55.097
Test Case 'ANTBMSProtocolTests.testSampleFreshnessUsesMonotonicAgeAndRejectsClockReversal' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testSignedFieldsMissingSensorsAndCellFlags' started at 2026-12-01 17:37:55.097
Test Case 'ANTBMSProtocolTests.testSignedFieldsMissingSensorsAndCellFlags' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testWrongFunctionAddressRegisterAndTruncatedLayoutAreRejected' started at 2026-12-01 17:37:55.097
Test Case 'ANTBMSProtocolTests.testWrongFunctionAddressRegisterAndTruncatedLayoutAreRejected' passed (0.001 seconds)
Test Suite 'ANTBMSProtocolTests' passed at 2026-12-01 17:37:55.098
	 Executed 10 tests, with 0 failures (0 unexpected) in 0.067 (0.067) seconds
Test Suite 'ANTBMSRideRecordTests' started at 2026-12-01 17:37:55.099
Test Case 'ANTBMSRideRecordTests.testBMSFilterDistinguishesDevicesWithTheSameVehicleName' started at 2026-12-01 17:37:55.099
Test Case 'ANTBMSRideRecordTests.testBMSFilterDistinguishesDevicesWithTheSameVehicleName' passed (0.001 seconds)
Test Case 'ANTBMSRideRecordTests.testCheckpointsReplaceTheSameRecordAndCompletionKeepsIdentity' started at 2026-12-01 17:37:55.100
Test Case 'ANTBMSRideRecordTests.testCheckpointsReplaceTheSameRecordAndCompletionKeepsIdentity' passed (0.003 seconds)
Test Case 'ANTBMSRideRecordTests.testCurrentRecordIsNotPresentedAsAnInterruptedFragmentOrCompletedRide' started at 2026-12-01 17:37:55.103
Test Case 'ANTBMSRideRecordTests.testCurrentRecordIsNotPresentedAsAnInterruptedFragmentOrCompletedRide' passed (0.0 seconds)
Test Case 'ANTBMSRideRecordTests.testLegacyRecordWithoutDeviceOrVehicleFieldsRemainsReadable' started at 2026-12-01 17:37:55.103
Test Case 'ANTBMSRideRecordTests.testLegacyRecordWithoutDeviceOrVehicleFieldsRemainsReadable' passed (0.001 seconds)
Test Case 'ANTBMSRideRecordTests.testLocalDateFiltersIncludeTheBoundaryDayAndExcludeFutureDays' started at 2026-12-01 17:37:55.104
Test Case 'ANTBMSRideRecordTests.testLocalDateFiltersIncludeTheBoundaryDayAndExcludeFutureDays' passed (0.0 seconds)
Test Case 'ANTBMSRideRecordTests.testStoreRetainsTwentyMostRecentlySavedRecordsAndDeletesOnlyRequestedOne' started at 2026-12-01 17:37:55.105
Test Case 'ANTBMSRideRecordTests.testStoreRetainsTwentyMostRecentlySavedRecordsAndDeletesOnlyRequestedOne' passed (0.027 seconds)
Test Case 'ANTBMSRideRecordTests.testVehicleIdentitySurvivesRenameAndLegacyRecordsUseSavedName' started at 2026-12-01 17:37:55.132
Test Case 'ANTBMSRideRecordTests.testVehicleIdentitySurvivesRenameAndLegacyRecordsUseSavedName' passed (0.0 seconds)
Test Suite 'ANTBMSRideRecordTests' passed at 2026-12-01 17:37:55.132
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.034 (0.034) seconds
Test Suite 'ANTBMSSessionStatisticsTests' started at 2026-12-01 17:37:55.132
Test Case 'ANTBMSSessionStatisticsTests.testCSVIncludesIntervalExtremaAndOutageBoundaries' started at 2026-12-01 17:37:55.132
Test Case 'ANTBMSSessionStatisticsTests.testCSVIncludesIntervalExtremaAndOutageBoundaries' passed (0.001 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testDuplicatesStaleFramesClockReversalAndOutagesDoNotCountAsRidingTime' started at 2026-12-01 17:37:55.133
Test Case 'ANTBMSSessionStatisticsTests.testDuplicatesStaleFramesClockReversalAndOutagesDoNotCountAsRidingTime' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testEmptyCSVHasOnlyTheHeaderAndLongSessionsExportOnlyRetainedIntervals' started at 2026-12-01 17:37:55.134
Test Case 'ANTBMSSessionStatisticsTests.testEmptyCSVHasOnlyTheHeaderAndLongSessionsExportOnlyRetainedIntervals' passed (0.03 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testMissingSensorsStayUnknownInSummary' started at 2026-12-01 17:37:55.164
Test Case 'ANTBMSSessionStatisticsTests.testMissingSensorsStayUnknownInSummary' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testOldRecordRemainsReadableWithoutInventingLostExtrema' started at 2026-12-01 17:37:55.164
Test Case 'ANTBMSSessionStatisticsTests.testOldRecordRemainsReadableWithoutInventingLostExtrema' passed (0.003 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testOutageStartsNewSegmentEvenWhenItIsShorterThanOldPlotThreshold' started at 2026-12-01 17:37:55.168
Test Case 'ANTBMSSessionStatisticsTests.testOutageStartsNewSegmentEvenWhenItIsShorterThanOldPlotThreshold' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testShortVoltageSagBetweenFiveSecondSnapshotsIsPreserved' started at 2026-12-01 17:37:55.168
Test Case 'ANTBMSSessionStatisticsTests.testShortVoltageSagBetweenFiveSecondSnapshotsIsPreserved' passed (0.001 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testStatisticsPreserveSocRangeAndSignedCurrentMagnitude' started at 2026-12-01 17:37:55.169
Test Case 'ANTBMSSessionStatisticsTests.testStatisticsPreserveSocRangeAndSignedCurrentMagnitude' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testTrendIsBoundedWithoutDiscardingWholeSessionStatistics' started at 2026-12-01 17:37:55.169
Test Case 'ANTBMSSessionStatisticsTests.testTrendIsBoundedWithoutDiscardingWholeSessionStatistics' passed (0.005 seconds)
Test Suite 'ANTBMSSessionStatisticsTests' passed at 2026-12-01 17:37:55.174
	 Executed 9 tests, with 0 failures (0 unexpected) in 0.041 (0.041) seconds
Test Suite 'BMSCapacityTests' started at 2026-12-01 17:37:55.174
Test Case 'BMSCapacityTests.testCapacitySourceAndCalculatedRemainingExplanationStayExplicit' started at 2026-12-01 17:37:55.174
Test Case 'BMSCapacityTests.testCapacitySourceAndCalculatedRemainingExplanationStayExplicit' passed (0.001 seconds)
Test Case 'BMSCapacityTests.testLegacyProtocolsDoNotAdvertiseUnsupportedCapacity' started at 2026-12-01 17:37:55.175
Test Case 'BMSCapacityTests.testLegacyProtocolsDoNotAdvertiseUnsupportedCapacity' passed (0.0 seconds)
Test Case 'BMSCapacityTests.testReportedZeroRemainsAvailableAndMissingDataRemainsUnknown' started at 2026-12-01 17:37:55.175
Test Case 'BMSCapacityTests.testReportedZeroRemainsAvailableAndMissingDataRemainsUnknown' passed (0.0 seconds)
Test Suite 'BMSCapacityTests' passed at 2026-12-01 17:37:55.175
	 Executed 3 tests, with 0 failures (0 unexpected) in 0.001 (0.001) seconds
Test Suite 'BMSDLTests' started at 2026-12-01 17:37:55.175
Test Case 'BMSDLTests.testAESCBCAgainstNISTKnownAnswerAndZeroPadding' started at 2026-12-01 17:37:55.175
Test Case 'BMSDLTests.testAESCBCAgainstNISTKnownAnswerAndZeroPadding' passed (0.002 seconds)
Test Case 'BMSDLTests.testBadChecksumPaddingAndReplayDoNotRefreshData' started at 2026-12-01 17:37:55.177
Test Case 'BMSDLTests.testBadChecksumPaddingAndReplayDoNotRefreshData' passed (0.014 seconds)
Test Case 'BMSDLTests.testCategoriesPartitionFamiliesWithStableOrderAndPreserveSavedIDs' started at 2026-12-01 17:37:55.191
Test Case 'BMSDLTests.testCategoriesPartitionFamiliesWithStableOrderAndPreserveSavedIDs' passed (0.001 seconds)
Test Case 'BMSDLTests.testECDHMatchesBothPeersAndSessionsHaveFreshKeys' started at 2026-12-01 17:37:55.192
Test Case 'BMSDLTests.testECDHMatchesBothPeersAndSessionsHaveFreshKeys' passed (0.019 seconds)
Test Case 'BMSDLTests.testEveryCiphertextSplitPointIsAccepted' started at 2026-12-01 17:37:55.210
Test Case 'BMSDLTests.testEveryCiphertextSplitPointIsAccepted' passed (0.034 seconds)
Test Case 'BMSDLTests.testFragmentedEncryptedRoundTripAndPollingCadence' started at 2026-12-01 17:37:55.245
Test Case 'BMSDLTests.testFragmentedEncryptedRoundTripAndPollingCadence' passed (0.014 seconds)
Test Case 'BMSDLTests.testFullLayoutMatchesReferenceAndSharedPresentation' started at 2026-12-01 17:37:55.258
Test Case 'BMSDLTests.testFullLayoutMatchesReferenceAndSharedPresentation' passed (0.0 seconds)
Test Case 'BMSDLTests.testIdentificationRequiresNameOrFullManufacturerMarker' started at 2026-12-01 17:37:55.259
Test Case 'BMSDLTests.testIdentificationRequiresNameOrFullManufacturerMarker' passed (0.005 seconds)
Test Case 'BMSDLTests.testInvalidHandshakeAndNoiseCannotStartReads' started at 2026-12-01 17:37:55.263
Test Case 'BMSDLTests.testInvalidHandshakeAndNoiseCannotStartReads' passed (0.009 seconds)
Test Case 'BMSDLTests.testNegativeCurrentPowerTemperatureAndOldCellScaling' started at 2026-12-01 17:37:55.273
Test Case 'BMSDLTests.testNegativeCurrentPowerTemperatureAndOldCellScaling' passed (0.001 seconds)
Test Case 'BMSDLTests.testReadRequestPublishedVectorAndWhitelist' started at 2026-12-01 17:37:55.274
Test Case 'BMSDLTests.testReadRequestPublishedVectorAndWhitelist' passed (0.005 seconds)
Test Case 'BMSDLTests.testSecp256k1PublishedTwoGeneratorPointAndInvalidPublicKeys' started at 2026-12-01 17:37:55.278
Test Case 'BMSDLTests.testSecp256k1PublishedTwoGeneratorPointAndInvalidPublicKeys' passed (0.004 seconds)
Test Case 'BMSDLTests.testShortLayoutDoesNotInventCyclesAndComputesDelta' started at 2026-12-01 17:37:55.282
Test Case 'BMSDLTests.testShortLayoutDoesNotInventCyclesAndComputesDelta' passed (0.0 seconds)
Test Case 'BMSDLTests.testTimedOutReplyAndOversizedInputRemainBoundedAndRetryable' started at 2026-12-01 17:37:55.282
Test Case 'BMSDLTests.testTimedOutReplyAndOversizedInputRemainBoundedAndRetryable' passed (0.014 seconds)
Test Case 'BMSDLTests.testTruncatedAndOutOfRangeLayoutsAreRejected' started at 2026-12-01 17:37:55.296
Test Case 'BMSDLTests.testTruncatedAndOutOfRangeLayoutsAreRejected' passed (0.0 seconds)
Test Case 'BMSDLTests.testWrongSerialFunctionAndPacketCountersDoNotConfirmData' started at 2026-12-01 17:37:55.297
Test Case 'BMSDLTests.testWrongSerialFunctionAndPacketCountersDoNotConfirmData' passed (0.015 seconds)
Test Case 'BMSDLTests.testZeroAndMissingFieldsStayDistinctAndCellIndicesArePreserved' started at 2026-12-01 17:37:55.311
Test Case 'BMSDLTests.testZeroAndMissingFieldsStayDistinctAndCellIndicesArePreserved' passed (0.001 seconds)
Test Suite 'BMSDLTests' passed at 2026-12-01 17:37:55.312
	 Executed 17 tests, with 0 failures (0 unexpected) in 0.136 (0.136) seconds
Test Suite 'BMSLuXingTests' started at 2026-12-01 17:37:55.312
Test Case 'BMSLuXingTests.testAuxiliaryMetadataCannotPublishOrReplaceVoltage' started at 2026-12-01 17:37:55.312
Test Case 'BMSLuXingTests.testAuxiliaryMetadataCannotPublishOrReplaceVoltage' passed (0.002 seconds)
Test Case 'BMSLuXingTests.testCRCFailureTruncationAndDuplicateDoNotRefresh' started at 2026-12-01 17:37:55.314
Test Case 'BMSLuXingTests.testCRCFailureTruncationAndDuplicateDoNotRefresh' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testEveryFragmentSplitAndNoiseRecovery' started at 2026-12-01 17:37:55.315
Test Case 'BMSLuXingTests.testEveryFragmentSplitAndNoiseRecovery' passed (0.05 seconds)
Test Case 'BMSLuXingTests.testFourExactReadRequestsAndWhitelist' started at 2026-12-01 17:37:55.366
Test Case 'BMSLuXingTests.testFourExactReadRequestsAndWhitelist' passed (0.003 seconds)
Test Case 'BMSLuXingTests.testIdentificationChannelsAndSavedFamily' started at 2026-12-01 17:37:55.368
Test Case 'BMSLuXingTests.testIdentificationChannelsAndSavedFamily' passed (0.0 seconds)
Test Case 'BMSLuXingTests.testMismatchedBlockCannotCompletePendingRealtime' started at 2026-12-01 17:37:55.369
Test Case 'BMSLuXingTests.testMismatchedBlockCannotCompletePendingRealtime' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testMissingSentinelsClearPreviousFieldsAndKeepSlots' started at 2026-12-01 17:37:55.370
Test Case 'BMSLuXingTests.testMissingSentinelsClearPreviousFieldsAndKeepSlots' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testOldAuxiliaryMetadataExpiresAndNewSessionHasNone' started at 2026-12-01 17:37:55.371
Test Case 'BMSLuXingTests.testOldAuxiliaryMetadataExpiresAndNewSessionHasNone' passed (0.003 seconds)
Test Case 'BMSLuXingTests.testPublishedHardwareFrameAndCRC' started at 2026-12-01 17:37:55.374
Test Case 'BMSLuXingTests.testPublishedHardwareFrameAndCRC' passed (0.002 seconds)
Test Case 'BMSLuXingTests.testSharedCapabilitiesStatisticsAndCSVUseMeterVoltage' started at 2026-12-01 17:37:55.375
Test Case 'BMSLuXingTests.testSharedCapabilitiesStatisticsAndCSVUseMeterVoltage' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testSyntheticRealtimeUnitsDirectionCapacityAndCellIndices' started at 2026-12-01 17:37:55.376
Test Case 'BMSLuXingTests.testSyntheticRealtimeUnitsDirectionCapacityAndCellIndices' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testTimeoutAndExceptionAdvancePastMissingOptionalBlocks' started at 2026-12-01 17:37:55.377
Test Case 'BMSLuXingTests.testTimeoutAndExceptionAdvancePastMissingOptionalBlocks' passed (0.0 seconds)
Test Case 'BMSLuXingTests.testUnsupportedLayoutAndAbsentTemperatureDoNotInventValues' started at 2026-12-01 17:37:55.377
Test Case 'BMSLuXingTests.testUnsupportedLayoutAndAbsentTemperatureDoNotInventValues' passed (0.002 seconds)
Test Case 'BMSLuXingTests.testZeroSOCAndCurrentStayValidAndInvalidSOCIsNotClamped' started at 2026-12-01 17:37:55.379
Test Case 'BMSLuXingTests.testZeroSOCAndCurrentStayValidAndInvalidSOCIsNotClamped' passed (0.001 seconds)
Test Suite 'BMSLuXingTests' passed at 2026-12-01 17:37:55.381
	 Executed 14 tests, with 0 failures (0 unexpected) in 0.068 (0.068) seconds
Test Suite 'BMSRecordingCoverageTests' started at 2026-12-01 17:37:55.381
Test Case 'BMSRecordingCoverageTests.testBackgroundGapIsDetectedWhenDataReturnsWithoutIntermediateTicks' started at 2026-12-01 17:37:55.381
Test Case 'BMSRecordingCoverageTests.testBackgroundGapIsDetectedWhenDataReturnsWithoutIntermediateTicks' passed (0.101 seconds)
Test Case 'BMSRecordingCoverageTests.testContinuousDataCoverageUsesRecordingStartAndFinishTimes' started at 2026-12-01 17:37:55.481
Test Case 'BMSRecordingCoverageTests.testContinuousDataCoverageUsesRecordingStartAndFinishTimes' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testDuplicateStaleAndReversedSamplesCannotImproveCoverage' started at 2026-12-01 17:37:55.482
Test Case 'BMSRecordingCoverageTests.testDuplicateStaleAndReversedSamplesCannotImproveCoverage' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testEmptyRecordingHasNoFakeCoverageAndCanStillTrackWaitTime' started at 2026-12-01 17:37:55.482
Test Case 'BMSRecordingCoverageTests.testEmptyRecordingHasNoFakeCoverageAndCanStillTrackWaitTime' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testInitialWaitingLowersCoverageWithoutInventingDisconnects' started at 2026-12-01 17:37:55.482
Test Case 'BMSRecordingCoverageTests.testInitialWaitingLowersCoverageWithoutInventingDisconnects' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testNewCoverageRoundTripAndLegacyMissingCoverageRemainReadable' started at 2026-12-01 17:37:55.482
Test Case 'BMSRecordingCoverageTests.testNewCoverageRoundTripAndLegacyMissingCoverageRemainReadable' passed (0.001 seconds)
Test Case 'BMSRecordingCoverageTests.testOutageStartsAfterFreshnessWindowAndCountsOnceAcrossRepeatedTicks' started at 2026-12-01 17:37:55.483
Test Case 'BMSRecordingCoverageTests.testOutageStartsAfterFreshnessWindowAndCountsOnceAcrossRepeatedTicks' passed (0.0 seconds)
Test Suite 'BMSRecordingCoverageTests' passed at 2026-12-01 17:37:55.483
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.103 (0.103) seconds
Test Suite 'BMSXiaohaTests' started at 2026-12-01 17:37:55.483
Test Case 'BMSXiaohaTests.testBroadcastFamilyNeverConnectsOrEmitsGATTRequests' started at 2026-12-01 17:37:55.483
Test Case 'BMSXiaohaTests.testBroadcastFamilyNeverConnectsOrEmitsGATTRequests' passed (0.0 seconds)
Test Case 'BMSXiaohaTests.testLabelsGroupingAndConnectionPresentationDescribeBroadcastOnly' started at 2026-12-01 17:37:55.484
Test Case 'BMSXiaohaTests.testLabelsGroupingAndConnectionPresentationDescribeBroadcastOnly' passed (0.0 seconds)
Test Case 'BMSXiaohaTests.testMissingBroadcastsExpireAndNewValidBroadcastRestoresFreshness' started at 2026-12-01 17:37:55.484
Test Case 'BMSXiaohaTests.testMissingBroadcastsExpireAndNewValidBroadcastRestoresFreshness' passed (0.0 seconds)
Test Case 'BMSXiaohaTests.testOnlyCompleteSOCNamesProduceValidPercentages' started at 2026-12-01 17:37:55.485
Test Case 'BMSXiaohaTests.testOnlyCompleteSOCNamesProduceValidPercentages' passed (0.001 seconds)
Test Case 'BMSXiaohaTests.testOnlySelectedDeviceAndEnabledBroadcastFamilyCanUpdate' started at 2026-12-01 17:37:55.485
Test Case 'BMSXiaohaTests.testOnlySelectedDeviceAndEnabledBroadcastFamilyCanUpdate' passed (0.0 seconds)
Test Case 'BMSXiaohaTests.testZeroSOCIsRealAndAllOtherFieldsRemainUnavailable' started at 2026-12-01 17:37:55.486
Test Case 'BMSXiaohaTests.testZeroSOCIsRealAndAllOtherFieldsRemainUnavailable' passed (0.101 seconds)
Test Suite 'BMSXiaohaTests' passed at 2026-12-01 17:37:55.587
	 Executed 6 tests, with 0 failures (0 unexpected) in 0.103 (0.103) seconds
Test Suite 'HuangjinTests' started at 2026-12-01 17:37:55.587
Test Case 'HuangjinTests.testActualIOSLogFragments' started at 2026-12-01 17:37:55.587
Test Case 'HuangjinTests.testActualIOSLogFragments' passed (0.002 seconds)
Test Case 'HuangjinTests.testCorruptFrameRejected' started at 2026-12-01 17:37:55.589
Test Case 'HuangjinTests.testCorruptFrameRejected' passed (0.0 seconds)
Test Case 'HuangjinTests.testFirstReadTimeoutStops' started at 2026-12-01 17:37:55.589
Test Case 'HuangjinTests.testFirstReadTimeoutStops' passed (0.0 seconds)
Test Case 'HuangjinTests.testOnlyReadCommandsAndSupportedScan' started at 2026-12-01 17:37:55.589
Test Case 'HuangjinTests.testOnlyReadCommandsAndSupportedScan' passed (0.0 seconds)
Test Suite 'HuangjinTests' passed at 2026-12-01 17:37:55.589
	 Executed 4 tests, with 0 failures (0 unexpected) in 0.003 (0.003) seconds
Test Suite 'MultibrandBMSTests' started at 2026-12-01 17:37:55.589
Test Case 'MultibrandBMSTests.testBrandNamesAndWeakServiceHintsDoNotSelectANTForUnknownDevice' started at 2026-12-01 17:37:55.590
Test Case 'MultibrandBMSTests.testBrandNamesAndWeakServiceHintsDoNotSelectANTForUnknownDevice' passed (0.001 seconds)
Test Case 'MultibrandBMSTests.testEveryFamilyUsesItsOwnCardLabelAndMissingFieldsStayUnknown' started at 2026-12-01 17:37:55.590
Test Case 'MultibrandBMSTests.testEveryFamilyUsesItsOwnCardLabelAndMissingFieldsStayUnknown' passed (0.001 seconds)
Test Case 'MultibrandBMSTests.testHexCredentialsRejectUnicodeWithoutOutOfBoundsAccess' started at 2026-12-01 17:37:55.591
Test Case 'MultibrandBMSTests.testHexCredentialsRejectUnicodeWithoutOutOfBoundsAccess' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDOptionalDirectLoginOnlyUsesSuppliedPassword' started at 2026-12-01 17:37:55.591
Test Case 'MultibrandBMSTests.testJBDOptionalDirectLoginOnlyUsesSuppliedPassword' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDPublishedBasicFrameAndPayloadTerminatorAreDecoded' started at 2026-12-01 17:37:55.591
Test Case 'MultibrandBMSTests.testJBDPublishedBasicFrameAndPayloadTerminatorAreDecoded' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDRejectsCorruptionAndPreservesRealZeroSOCAndCurrent' started at 2026-12-01 17:37:55.592
Test Case 'MultibrandBMSTests.testJBDRejectsCorruptionAndPreservesRealZeroSOCAndCurrent' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJK02Captured24And32CellLayoutsAndFragmentation' started at 2026-12-01 17:37:55.592
Test Case 'MultibrandBMSTests.testJK02Captured24And32CellLayoutsAndFragmentation' passed (0.006 seconds)
Test Case 'MultibrandBMSTests.testJK04CapturedFramesNeverInventCurrentSOCOrCapacity' started at 2026-12-01 17:37:55.599
Test Case 'MultibrandBMSTests.testJK04CapturedFramesNeverInventCurrentSOCOrCapacity' passed (0.003 seconds)
Test Case 'MultibrandBMSTests.testJKRejectsBadChecksumAndAmbiguousLayouts' started at 2026-12-01 17:37:55.601
Test Case 'MultibrandBMSTests.testJKRejectsBadChecksumAndAmbiguousLayouts' passed (0.002 seconds)
Test Case 'MultibrandBMSTests.testLanbaoSyntheticDualTablePreservesDeltaWithoutInventingCells' started at 2026-12-01 17:37:55.604
Test Case 'MultibrandBMSTests.testLanbaoSyntheticDualTablePreservesDeltaWithoutInventingCells' passed (0.102 seconds)
Test Case 'MultibrandBMSTests.testMalformedNoiseIsBoundedForAllParsers' started at 2026-12-01 17:37:55.705
Test Case 'MultibrandBMSTests.testMalformedNoiseIsBoundedForAllParsers' passed (0.058 seconds)
Test Case 'MultibrandBMSTests.testReadWhitelistAndSingleInFlightRequestForEverySupportedFamily' started at 2026-12-01 17:37:55.764
Test Case 'MultibrandBMSTests.testReadWhitelistAndSingleInFlightRequestForEverySupportedFamily' passed (0.005 seconds)
Test Case 'MultibrandBMSTests.testSupportedScopeAndExplicitFamilyOverrideStayStable' started at 2026-12-01 17:37:55.769
Test Case 'MultibrandBMSTests.testSupportedScopeAndExplicitFamilyOverrideStayStable' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testYanYangCapturedBFramesProduceKnownValues' started at 2026-12-01 17:37:55.769
Test Case 'MultibrandBMSTests.testYanYangCapturedBFramesProduceKnownValues' passed (0.003 seconds)
Test Case 'MultibrandBMSTests.testYanYangFallbackProbeAndAddressDiscoveryAreReadOnly' started at 2026-12-01 17:37:55.772
Test Case 'MultibrandBMSTests.testYanYangFallbackProbeAndAddressDiscoveryAreReadOnly' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testYanYangLegacyASyntheticDoesNotInventSOCOrCurrentDirection' started at 2026-12-01 17:37:55.772
Test Case 'MultibrandBMSTests.testYanYangLegacyASyntheticDoesNotInventSOCOrCurrentDirection' passed (0.002 seconds)
Test Suite 'MultibrandBMSTests' passed at 2026-12-01 17:37:55.774
	 Executed 16 tests, with 0 failures (0 unexpected) in 0.184 (0.184) seconds
Test Suite 'debug.xctest' passed at 2026-12-01 17:37:55.774
	 Executed 109 tests, with 0 failures (0 unexpected) in 0.849 (0.849) seconds
Test Suite 'All tests' passed at 2026-12-01 17:37:55.774
	 Executed 109 tests, with 0 failures (0 unexpected) in 0.849 (0.849) seconds
◇ Test run started.
↳ Testing Library Version: 6.2.1 (c9d57c83568b06d)
↳ Target Platform: x86_64-unknown-linux-gnu
✔ Test run with 0 tests in 0 suites passed after 0.001 seconds.
```

</details>

### 1.0.6.1 / Build 24

#### BMS-SPLIT-BUILD24.md

<details>
<summary>展开历史说明全文</summary>

#### Build 24 — 黄金锂电独立诊断拆分

版本仍为 1.0.6.1，Build 24。BMS 首页不再选择板型；进入连接设备、点击实际设备，弹出六种板型选项，再核对数据、确认保存。黄金锂电专用状态机、协议解析器、注册项及专用测试从主工程移除，移至独立 HuangjinBLE 工程。旧黄金锂电设备绑定清理，非黄金锂电设备及历史记录保留。原陆行协议厂商编号的“黄金锂电”文字映射不属于黄金锂电通信驱动，故保留。历史 CHANGELOG.md 和此前说明保留；此前黄金锂电诊断报告移至独立工具，历史描述不代表本版功能仍存在。

本版不恢复独立导航实验，不改动原有 CarPlay、视频链路、Logo、启动动画。保留此前公共 UUID 归一化、扫描超时、连接取消和日志等机制；非黄金锂电恢复原始板型选择及读取流程。完整工程不含本机认证资源及旧编译产物。

验证：剩余 BMS 测试 70/70（BUILD24-BMS-TESTS.txt），Swift 语法、版本、项目结构、旧车型完整性检查通过。未进行 Xcode 真机编译或签名，未验证其他六类保护板真实设备连接。

</details>

#### BUILD24-BMS-TESTS.txt

<details>
<summary>展开原始测试输出</summary>

```text
Building for debugging...
[0/13] Write sources
[2/13] Write swift-version--1BA0962812E73E12.txt
[4/25] Emitting module TDSCarKitCore
[5/27] Compiling TDSCarKitCore BMSYanYang.swift
[6/27] Compiling TDSCarKitCore Localization.swift
[7/27] Compiling TDSCarKitCore ANTBMSCardConfiguration.swift
[8/27] Compiling TDSCarKitCore ANTBMSProtocol.swift
[9/27] Compiling TDSCarKitCore ANTBMSRideRecords.swift
[10/27] Compiling TDSCarKitCore ANTBMSSessionStatistics.swift
[11/27] Compiling TDSCarKitCore BMSExperience.swift
[12/27] Compiling TDSCarKitCore BMSFamily.swift
[13/27] Compiling TDSCarKitCore BMSFieldCapabilities.swift
[14/27] Compiling TDSCarKitCore BMSJBDJK.swift
[15/27] Compiling TDSCarKitCore BMSLanbao.swift
[16/27] Compiling TDSCarKitCore BMSLuXing.swift
[17/27] Compiling TDSCarKitCore BMSReadOnlyProtocol.swift
[18/28] Wrapping AST for TDSCarKitCore for debugging
[20/35] Compiling TDSCarKitCoreTests BMSRecordingCoverageTests.swift
[21/36] Emitting module TDSCarKitCoreTests
[22/36] Compiling TDSCarKitCoreTests ANTBMSCardConfigurationTests.swift
[23/36] Compiling TDSCarKitCoreTests ANTBMSProtocolTests.swift
[24/36] Compiling TDSCarKitCoreTests BMSLuXingTests.swift
[25/36] Compiling TDSCarKitCoreTests ANTBMSRideRecordTests.swift
[26/36] Compiling TDSCarKitCoreTests ANTBMSSessionStatisticsTests.swift
[27/36] Compiling TDSCarKitCoreTests MultibrandBMSTests.swift
[28/37] /tmp/carwithin-bms-tests.6jw6Q2/.build/x86_64-unknown-linux-gnu/debug/ANTBMSProtocolValidationPackageDiscoveredTests.derived/all-discovered-tests.swift
[29/37] Write sources
[30/37] Wrapping AST for TDSCarKitCoreTests for debugging
[32/40] Compiling ANTBMSProtocolValidationPackageDiscoveredTests all-discovered-tests.swift
[33/40] Compiling ANTBMSProtocolValidationPackageDiscoveredTests TDSCarKitCoreTests.swift
[34/40] Emitting module ANTBMSProtocolValidationPackageDiscoveredTests
[35/41] /tmp/carwithin-bms-tests.6jw6Q2/.build/x86_64-unknown-linux-gnu/debug/ANTBMSProtocolValidationPackageTests.derived/runner.swift
[36/41] Write sources
[37/41] Wrapping AST for ANTBMSProtocolValidationPackageDiscoveredTests for debugging
[39/43] Compiling ANTBMSProtocolValidationPackageTests runner.swift
[40/43] Emitting module ANTBMSProtocolValidationPackageTests
[41/44] Wrapping AST for ANTBMSProtocolValidationPackageTests for debugging
[42/44] Write Objects.LinkFileList
[43/44] Linking ANTBMSProtocolValidationPackageTests.xctest
Build complete! (9.36s)
Test Suite 'All tests' started at 2026-12-01 04:59:55.291
Test Suite 'debug.xctest' started at 2026-12-01 04:59:55.292
Test Suite 'ANTBMSCardConfigurationTests' started at 2026-12-01 04:59:55.292
Test Case 'ANTBMSCardConfigurationTests.testCompactCardKeepsVoltageAndSpreadOnOneLine' started at 2026-12-01 04:59:55.292
Test Case 'ANTBMSCardConfigurationTests.testCompactCardKeepsVoltageAndSpreadOnOneLine' passed (0.002 seconds)
Test Case 'ANTBMSCardConfigurationTests.testCustomOrderIsRenderedAndSurvivesTogglingAndRestoring' started at 2026-12-01 04:59:55.294
Test Case 'ANTBMSCardConfigurationTests.testCustomOrderIsRenderedAndSurvivesTogglingAndRestoring' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testExistingPositionsAndBackgroundSurviveUpgrade' started at 2026-12-01 04:59:55.295
Test Case 'ANTBMSCardConfigurationTests.testExistingPositionsAndBackgroundSurviveUpgrade' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testExistingUsersKeepAllSixMetricsInTwoLines' started at 2026-12-01 04:59:55.295
Test Case 'ANTBMSCardConfigurationTests.testExistingUsersKeepAllSixMetricsInTwoLines' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testLastMetricCannotBeHiddenAndSelectionCanBeSavedAndRestored' started at 2026-12-01 04:59:55.295
Test Case 'ANTBMSCardConfigurationTests.testLastMetricCannotBeHiddenAndSelectionCanBeSavedAndRestored' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testMissingSensorsAreUnknownAndAlarmSurvivesFieldSelection' started at 2026-12-01 04:59:55.295
Test Case 'ANTBMSCardConfigurationTests.testMissingSensorsAreUnknownAndAlarmSurvivesFieldSelection' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testSavedFieldsNormalizeDuplicatesAndUnknownValues' started at 2026-12-01 04:59:55.295
Test Case 'ANTBMSCardConfigurationTests.testSavedFieldsNormalizeDuplicatesAndUnknownValues' passed (0.0 seconds)
Test Suite 'ANTBMSCardConfigurationTests' passed at 2026-12-01 04:59:55.295
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.003 (0.003) seconds
Test Suite 'ANTBMSProtocolTests' started at 2026-12-01 04:59:55.295
Test Case 'ANTBMSProtocolTests.testCorruptCRCNoiseAndConcatenatedFramesResynchronize' started at 2026-12-01 04:59:55.295
Test Case 'ANTBMSProtocolTests.testCorruptCRCNoiseAndConcatenatedFramesResynchronize' passed (0.001 seconds)
Test Case 'ANTBMSProtocolTests.testEveryPossibleBLEFragmentBoundary' started at 2026-12-01 04:59:55.296
Test Case 'ANTBMSProtocolTests.testEveryPossibleBLEFragmentBoundary' passed (0.047 seconds)
Test Case 'ANTBMSProtocolTests.testInvalidSOCAndShortLayoutDoNotPublishReadings' started at 2026-12-01 04:59:55.343
Test Case 'ANTBMSProtocolTests.testInvalidSOCAndShortLayoutDoNotPublishReadings' passed (0.101 seconds)
Test Case 'ANTBMSProtocolTests.testNoiseBufferIsBounded' started at 2026-12-01 04:59:55.444
Test Case 'ANTBMSProtocolTests.testNoiseBufferIsBounded' passed (0.002 seconds)
Test Case 'ANTBMSProtocolTests.testOperatingStateBitsDoNotBecomeBatteryAlarms' started at 2026-12-01 04:59:55.446
Test Case 'ANTBMSProtocolTests.testOperatingStateBitsDoNotBecomeBatteryAlarms' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testQueryMatchesRecordedReadOnlyCommand' started at 2026-12-01 04:59:55.447
Test Case 'ANTBMSProtocolTests.testQueryMatchesRecordedReadOnlyCommand' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testRecordedFrameMatchesUpstreamDeviceReadings' started at 2026-12-01 04:59:55.447
Test Case 'ANTBMSProtocolTests.testRecordedFrameMatchesUpstreamDeviceReadings' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testSampleFreshnessUsesMonotonicAgeAndRejectsClockReversal' started at 2026-12-01 04:59:55.447
Test Case 'ANTBMSProtocolTests.testSampleFreshnessUsesMonotonicAgeAndRejectsClockReversal' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testSignedFieldsMissingSensorsAndCellFlags' started at 2026-12-01 04:59:55.447
Test Case 'ANTBMSProtocolTests.testSignedFieldsMissingSensorsAndCellFlags' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testWrongFunctionAddressRegisterAndTruncatedLayoutAreRejected' started at 2026-12-01 04:59:55.448
Test Case 'ANTBMSProtocolTests.testWrongFunctionAddressRegisterAndTruncatedLayoutAreRejected' passed (0.001 seconds)
Test Suite 'ANTBMSProtocolTests' passed at 2026-12-01 04:59:55.448
	 Executed 10 tests, with 0 failures (0 unexpected) in 0.153 (0.153) seconds
Test Suite 'ANTBMSRideRecordTests' started at 2026-12-01 04:59:55.449
Test Case 'ANTBMSRideRecordTests.testBMSFilterDistinguishesDevicesWithTheSameVehicleName' started at 2026-12-01 04:59:55.449
Test Case 'ANTBMSRideRecordTests.testBMSFilterDistinguishesDevicesWithTheSameVehicleName' passed (0.001 seconds)
Test Case 'ANTBMSRideRecordTests.testCheckpointsReplaceTheSameRecordAndCompletionKeepsIdentity' started at 2026-12-01 04:59:55.450
Test Case 'ANTBMSRideRecordTests.testCheckpointsReplaceTheSameRecordAndCompletionKeepsIdentity' passed (0.003 seconds)
Test Case 'ANTBMSRideRecordTests.testCurrentRecordIsNotPresentedAsAnInterruptedFragmentOrCompletedRide' started at 2026-12-01 04:59:55.453
Test Case 'ANTBMSRideRecordTests.testCurrentRecordIsNotPresentedAsAnInterruptedFragmentOrCompletedRide' passed (0.0 seconds)
Test Case 'ANTBMSRideRecordTests.testLegacyRecordWithoutDeviceOrVehicleFieldsRemainsReadable' started at 2026-12-01 04:59:55.453
Test Case 'ANTBMSRideRecordTests.testLegacyRecordWithoutDeviceOrVehicleFieldsRemainsReadable' passed (0.001 seconds)
Test Case 'ANTBMSRideRecordTests.testLocalDateFiltersIncludeTheBoundaryDayAndExcludeFutureDays' started at 2026-12-01 04:59:55.454
Test Case 'ANTBMSRideRecordTests.testLocalDateFiltersIncludeTheBoundaryDayAndExcludeFutureDays' passed (0.0 seconds)
Test Case 'ANTBMSRideRecordTests.testStoreRetainsTwentyMostRecentlySavedRecordsAndDeletesOnlyRequestedOne' started at 2026-12-01 04:59:55.454
Test Case 'ANTBMSRideRecordTests.testStoreRetainsTwentyMostRecentlySavedRecordsAndDeletesOnlyRequestedOne' passed (0.016 seconds)
Test Case 'ANTBMSRideRecordTests.testVehicleIdentitySurvivesRenameAndLegacyRecordsUseSavedName' started at 2026-12-01 04:59:55.471
Test Case 'ANTBMSRideRecordTests.testVehicleIdentitySurvivesRenameAndLegacyRecordsUseSavedName' passed (0.0 seconds)
Test Suite 'ANTBMSRideRecordTests' passed at 2026-12-01 04:59:55.471
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.022 (0.022) seconds
Test Suite 'ANTBMSSessionStatisticsTests' started at 2026-12-01 04:59:55.471
Test Case 'ANTBMSSessionStatisticsTests.testCSVIncludesIntervalExtremaAndOutageBoundaries' started at 2026-12-01 04:59:55.471
Test Case 'ANTBMSSessionStatisticsTests.testCSVIncludesIntervalExtremaAndOutageBoundaries' passed (0.001 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testDuplicatesStaleFramesClockReversalAndOutagesDoNotCountAsRidingTime' started at 2026-12-01 04:59:55.472
Test Case 'ANTBMSSessionStatisticsTests.testDuplicatesStaleFramesClockReversalAndOutagesDoNotCountAsRidingTime' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testEmptyCSVHasOnlyTheHeaderAndLongSessionsExportOnlyRetainedIntervals' started at 2026-12-01 04:59:55.472
Test Case 'ANTBMSSessionStatisticsTests.testEmptyCSVHasOnlyTheHeaderAndLongSessionsExportOnlyRetainedIntervals' passed (0.019 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testMissingSensorsStayUnknownInSummary' started at 2026-12-01 04:59:55.491
Test Case 'ANTBMSSessionStatisticsTests.testMissingSensorsStayUnknownInSummary' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testOldRecordRemainsReadableWithoutInventingLostExtrema' started at 2026-12-01 04:59:55.491
Test Case 'ANTBMSSessionStatisticsTests.testOldRecordRemainsReadableWithoutInventingLostExtrema' passed (0.001 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testOutageStartsNewSegmentEvenWhenItIsShorterThanOldPlotThreshold' started at 2026-12-01 04:59:55.492
Test Case 'ANTBMSSessionStatisticsTests.testOutageStartsNewSegmentEvenWhenItIsShorterThanOldPlotThreshold' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testShortVoltageSagBetweenFiveSecondSnapshotsIsPreserved' started at 2026-12-01 04:59:55.493
Test Case 'ANTBMSSessionStatisticsTests.testShortVoltageSagBetweenFiveSecondSnapshotsIsPreserved' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testStatisticsPreserveSocRangeAndSignedCurrentMagnitude' started at 2026-12-01 04:59:55.493
Test Case 'ANTBMSSessionStatisticsTests.testStatisticsPreserveSocRangeAndSignedCurrentMagnitude' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testTrendIsBoundedWithoutDiscardingWholeSessionStatistics' started at 2026-12-01 04:59:55.493
Test Case 'ANTBMSSessionStatisticsTests.testTrendIsBoundedWithoutDiscardingWholeSessionStatistics' passed (0.104 seconds)
Test Suite 'ANTBMSSessionStatisticsTests' passed at 2026-12-01 04:59:55.597
	 Executed 9 tests, with 0 failures (0 unexpected) in 0.126 (0.126) seconds
Test Suite 'BMSLuXingTests' started at 2026-12-01 04:59:55.597
Test Case 'BMSLuXingTests.testAuxiliaryMetadataCannotPublishOrReplaceVoltage' started at 2026-12-01 04:59:55.597
Test Case 'BMSLuXingTests.testAuxiliaryMetadataCannotPublishOrReplaceVoltage' passed (0.003 seconds)
Test Case 'BMSLuXingTests.testCRCFailureTruncationAndDuplicateDoNotRefresh' started at 2026-12-01 04:59:55.600
Test Case 'BMSLuXingTests.testCRCFailureTruncationAndDuplicateDoNotRefresh' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testEveryFragmentSplitAndNoiseRecovery' started at 2026-12-01 04:59:55.601
Test Case 'BMSLuXingTests.testEveryFragmentSplitAndNoiseRecovery' passed (0.036 seconds)
Test Case 'BMSLuXingTests.testFourExactReadRequestsAndWhitelist' started at 2026-12-01 04:59:55.637
Test Case 'BMSLuXingTests.testFourExactReadRequestsAndWhitelist' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testIdentificationChannelsAndSavedFamily' started at 2026-12-01 04:59:55.638
Test Case 'BMSLuXingTests.testIdentificationChannelsAndSavedFamily' passed (0.002 seconds)
Test Case 'BMSLuXingTests.testMismatchedBlockCannotCompletePendingRealtime' started at 2026-12-01 04:59:55.640
Test Case 'BMSLuXingTests.testMismatchedBlockCannotCompletePendingRealtime' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testMissingSentinelsClearPreviousFieldsAndKeepSlots' started at 2026-12-01 04:59:55.640
Test Case 'BMSLuXingTests.testMissingSentinelsClearPreviousFieldsAndKeepSlots' passed (0.0 seconds)
Test Case 'BMSLuXingTests.testOldAuxiliaryMetadataExpiresAndNewSessionHasNone' started at 2026-12-01 04:59:55.641
Test Case 'BMSLuXingTests.testOldAuxiliaryMetadataExpiresAndNewSessionHasNone' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testPublishedHardwareFrameAndCRC' started at 2026-12-01 04:59:55.642
Test Case 'BMSLuXingTests.testPublishedHardwareFrameAndCRC' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testSharedCapabilitiesStatisticsAndCSVUseMeterVoltage' started at 2026-12-01 04:59:55.642
Test Case 'BMSLuXingTests.testSharedCapabilitiesStatisticsAndCSVUseMeterVoltage' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testSyntheticRealtimeUnitsDirectionCapacityAndCellIndices' started at 2026-12-01 04:59:55.643
Test Case 'BMSLuXingTests.testSyntheticRealtimeUnitsDirectionCapacityAndCellIndices' passed (0.0 seconds)
Test Case 'BMSLuXingTests.testTimeoutAndExceptionAdvancePastMissingOptionalBlocks' started at 2026-12-01 04:59:55.644
Test Case 'BMSLuXingTests.testTimeoutAndExceptionAdvancePastMissingOptionalBlocks' passed (0.0 seconds)
Test Case 'BMSLuXingTests.testUnsupportedLayoutAndAbsentTemperatureDoNotInventValues' started at 2026-12-01 04:59:55.644
Test Case 'BMSLuXingTests.testUnsupportedLayoutAndAbsentTemperatureDoNotInventValues' passed (0.102 seconds)
Test Case 'BMSLuXingTests.testZeroSOCAndCurrentStayValidAndInvalidSOCIsNotClamped' started at 2026-12-01 04:59:55.746
Test Case 'BMSLuXingTests.testZeroSOCAndCurrentStayValidAndInvalidSOCIsNotClamped' passed (0.001 seconds)
Test Suite 'BMSLuXingTests' passed at 2026-12-01 04:59:55.748
	 Executed 14 tests, with 0 failures (0 unexpected) in 0.15 (0.15) seconds
Test Suite 'BMSRecordingCoverageTests' started at 2026-12-01 04:59:55.748
Test Case 'BMSRecordingCoverageTests.testBackgroundGapIsDetectedWhenDataReturnsWithoutIntermediateTicks' started at 2026-12-01 04:59:55.748
Test Case 'BMSRecordingCoverageTests.testBackgroundGapIsDetectedWhenDataReturnsWithoutIntermediateTicks' passed (0.1 seconds)
Test Case 'BMSRecordingCoverageTests.testContinuousDataCoverageUsesRecordingStartAndFinishTimes' started at 2026-12-01 04:59:55.848
Test Case 'BMSRecordingCoverageTests.testContinuousDataCoverageUsesRecordingStartAndFinishTimes' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testDuplicateStaleAndReversedSamplesCannotImproveCoverage' started at 2026-12-01 04:59:55.848
Test Case 'BMSRecordingCoverageTests.testDuplicateStaleAndReversedSamplesCannotImproveCoverage' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testEmptyRecordingHasNoFakeCoverageAndCanStillTrackWaitTime' started at 2026-12-01 04:59:55.848
Test Case 'BMSRecordingCoverageTests.testEmptyRecordingHasNoFakeCoverageAndCanStillTrackWaitTime' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testInitialWaitingLowersCoverageWithoutInventingDisconnects' started at 2026-12-01 04:59:55.848
Test Case 'BMSRecordingCoverageTests.testInitialWaitingLowersCoverageWithoutInventingDisconnects' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testNewCoverageRoundTripAndLegacyMissingCoverageRemainReadable' started at 2026-12-01 04:59:55.849
Test Case 'BMSRecordingCoverageTests.testNewCoverageRoundTripAndLegacyMissingCoverageRemainReadable' passed (0.001 seconds)
Test Case 'BMSRecordingCoverageTests.testOutageStartsAfterFreshnessWindowAndCountsOnceAcrossRepeatedTicks' started at 2026-12-01 04:59:55.849
Test Case 'BMSRecordingCoverageTests.testOutageStartsAfterFreshnessWindowAndCountsOnceAcrossRepeatedTicks' passed (0.0 seconds)
Test Suite 'BMSRecordingCoverageTests' passed at 2026-12-01 04:59:55.850
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.102 (0.102) seconds
Test Suite 'MultibrandBMSTests' started at 2026-12-01 04:59:55.850
Test Case 'MultibrandBMSTests.testBrandNamesAndWeakServiceHintsDoNotSelectANTForUnknownDevice' started at 2026-12-01 04:59:55.850
Test Case 'MultibrandBMSTests.testBrandNamesAndWeakServiceHintsDoNotSelectANTForUnknownDevice' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testEveryFamilyUsesItsOwnCardLabelAndMissingFieldsStayUnknown' started at 2026-12-01 04:59:55.850
Test Case 'MultibrandBMSTests.testEveryFamilyUsesItsOwnCardLabelAndMissingFieldsStayUnknown' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testHexCredentialsRejectUnicodeWithoutOutOfBoundsAccess' started at 2026-12-01 04:59:55.850
Test Case 'MultibrandBMSTests.testHexCredentialsRejectUnicodeWithoutOutOfBoundsAccess' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDOptionalDirectLoginOnlyUsesSuppliedPassword' started at 2026-12-01 04:59:55.850
Test Case 'MultibrandBMSTests.testJBDOptionalDirectLoginOnlyUsesSuppliedPassword' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDPublishedBasicFrameAndPayloadTerminatorAreDecoded' started at 2026-12-01 04:59:55.851
Test Case 'MultibrandBMSTests.testJBDPublishedBasicFrameAndPayloadTerminatorAreDecoded' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDRejectsCorruptionAndPreservesRealZeroSOCAndCurrent' started at 2026-12-01 04:59:55.851
Test Case 'MultibrandBMSTests.testJBDRejectsCorruptionAndPreservesRealZeroSOCAndCurrent' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJK02Captured24And32CellLayoutsAndFragmentation' started at 2026-12-01 04:59:55.851
Test Case 'MultibrandBMSTests.testJK02Captured24And32CellLayoutsAndFragmentation' passed (0.005 seconds)
Test Case 'MultibrandBMSTests.testJK04CapturedFramesNeverInventCurrentSOCOrCapacity' started at 2026-12-01 04:59:55.856
Test Case 'MultibrandBMSTests.testJK04CapturedFramesNeverInventCurrentSOCOrCapacity' passed (0.002 seconds)
Test Case 'MultibrandBMSTests.testJKRejectsBadChecksumAndAmbiguousLayouts' started at 2026-12-01 04:59:55.858
Test Case 'MultibrandBMSTests.testJKRejectsBadChecksumAndAmbiguousLayouts' passed (0.002 seconds)
Test Case 'MultibrandBMSTests.testLanbaoSyntheticDualTablePreservesDeltaWithoutInventingCells' started at 2026-12-01 04:59:55.860
Test Case 'MultibrandBMSTests.testLanbaoSyntheticDualTablePreservesDeltaWithoutInventingCells' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testMalformedNoiseIsBoundedForAllParsers' started at 2026-12-01 04:59:55.861
Test Case 'MultibrandBMSTests.testMalformedNoiseIsBoundedForAllParsers' passed (0.037 seconds)
Test Case 'MultibrandBMSTests.testReadWhitelistAndSingleInFlightRequestForEverySupportedFamily' started at 2026-12-01 04:59:55.898
Test Case 'MultibrandBMSTests.testReadWhitelistAndSingleInFlightRequestForEverySupportedFamily' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testSupportedScopeAndExplicitFamilyOverrideStayStable' started at 2026-12-01 04:59:55.898
Test Case 'MultibrandBMSTests.testSupportedScopeAndExplicitFamilyOverrideStayStable' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testYanYangCapturedBFramesProduceKnownValues' started at 2026-12-01 04:59:55.899
Test Case 'MultibrandBMSTests.testYanYangCapturedBFramesProduceKnownValues' passed (0.001 seconds)
Test Case 'MultibrandBMSTests.testYanYangFallbackProbeAndAddressDiscoveryAreReadOnly' started at 2026-12-01 04:59:55.899
Test Case 'MultibrandBMSTests.testYanYangFallbackProbeAndAddressDiscoveryAreReadOnly' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testYanYangLegacyASyntheticDoesNotInventSOCOrCurrentDirection' started at 2026-12-01 04:59:55.900
Test Case 'MultibrandBMSTests.testYanYangLegacyASyntheticDoesNotInventSOCOrCurrentDirection' passed (0.101 seconds)
Test Suite 'MultibrandBMSTests' passed at 2026-12-01 04:59:56.001
	 Executed 16 tests, with 0 failures (0 unexpected) in 0.151 (0.151) seconds
Test Suite 'debug.xctest' passed at 2026-12-01 04:59:56.001
	 Executed 70 tests, with 0 failures (0 unexpected) in 0.707 (0.707) seconds
Test Suite 'All tests' passed at 2026-12-01 04:59:56.001
	 Executed 70 tests, with 0 failures (0 unexpected) in 0.707 (0.707) seconds
◇ Test run started.
↳ Testing Library Version: 6.2.1 (c9d57c83568b06d)
↳ Target Platform: x86_64-unknown-linux-gnu
✔ Test run with 0 tests in 0 suites passed after 0.001 seconds.
```

</details>

### 1.0.6 系列早期修订（Build 19 及以前）

#### CUSTOM-1.0.6.md

<details>
<summary>展开历史说明全文</summary>

#### CarWithin 1.0.6 自定义整合版

基线：用户提供的 CarWithin-1.0.6-source.tar.gz（1.0.6 / 18），不是 1.0.5 工程覆盖升级。保留上游许可证、版权声明和第三方许可文件。目录、Xcode 项目、Target、Scheme 和 IPA 名称统一为 CarWithin；底层内部模块名称不改。

##### 已整合
- 保留上游 AE4i Pro+ 原生分辨率、帧率、码率、H.264 档位及新增车型；未用 1.0.5 的车型协议替换。
- AppIcon 使用此前确认的原始图标文件（SHA256 93256c8f14c7e738a6b3382775620ed79d2d244322cab1f25fbe46f260ca3fc5），启动动画和关于页使用同版 BrandMark。
- 删除支持页三个入口和关于页三个入口；保留诊断、关于、检查更新、版权。官方更新可能覆盖自定义功能，不建议直接装官方 IPA 来更新此定制版。
- 原 1.0.6 的六种 BMS/电量计全部保留，新增第七种黄金锂电。电池与 BMS 顶部增加保护板选择，各板型保存确认设备，兼容旧版黄金设备记忆；开关关闭保留设备，重开尝试自动重连。完整 GATT 发现、标准 UUID 归一化、FF04 优先 FF00 备用、15 秒扫描超时和前台恢复；手动选择自己的设备，不自动连接陌生设备。
- 黄金锂电仅 DD03/DD04，FF01 通知、FF02 Write Without Response，校验状态、长度、尾字节、16 位补码；按文档解析源符号、bit7 比例、扩展尾、温度与单体数据。功率、充放电方向未知；DD04 单体信息在下一次基础读数发布，不延长过期基础读数的有效期。原有 BMS 记录和统计保留。
- 保留手机前台触屏和实时画面，不增加仅仪表开关。移植已知低风险视频处理优化、现代输出硬件解码优先及异常回退、缩放缓存/缓冲池；直传无画面时不立即请求关键帧，保留 10 秒看门狗。锁屏表现和功耗待实际测试。
- 已撤销不符合需求的独立高德手机版导航入口。原 CarPlay 导航界面不变；原生高德 CarPlay 内的骑行/驾车、摩托车/电动车/自行车及真实路线选择尚未实现，需要导航应用支持或独立地图导航模块。

##### Mac 使用
先备份正在使用的完整工程和自己的本地配置，再解压到独立目录测试。可用 Xcode 打开 CarWithin.xcodeproj 或运行 `bash build_ipa.sh`，输出 build/CarWithin-unsigned.ipa。脚本默认沿用此前的 com.hanlinlin.carwithin.dev bundle ID，可通过 TDS_BUNDLE_IDENTIFIER 环境变量调整。完整工程不含非公开认证材料、本地签名资源或 IPA。

##### 验证
- 本次移除错误导航入口后尚未重新执行完整测试；不宣称完成 iOS 构建。
- 黄金实测 DD03/DD04、分片、checksum 拒绝、允许命令、UUID 规范化已覆盖。
- 原 6.2 Legacy 完整性检查通过。
- macOS 车机测试脚本在 Linux 环境无法运行（CoreGraphics、macOS 专用目录等）；不宣称通过 Xcode、VideoToolbox、CoreBluetooth 或真机导航测试。Xcode 15.2 兼容处理仅完成源码迁移，尚未进行 Xcode 构建。

</details>

#### STABILITY-RECOVERY.md

<details>
<summary>展开历史说明全文</summary>

#### CarWithin 1.0.6 — stability recovery

Base: CarWithin-1.0.6-NoIndependentNavigation.zip. No independent navigation, new map SDK or changes to vehicle/BMS protocols. This is a defensive update, not a confirmed fix for the reported crash. An iOS .ips report is still required to identify the actual cause.

Changes:
- Keep the NSData backing SPS/PPS/VPS pointers alive during synchronous CoreMedia format creation (local display, instrument decoder, Zeeho relay).
- Reject out-of-range persisted Wi-Fi channel integers without trapping; fallback to 36.
- Serialize UI diagnostic logging on the main thread; record iOS memory warnings.
- On first launch of this update, or after an interrupted startup/projection marker, pause BMS automatic connection and the existing experimental instrument auto-start for this launch. Saved settings and device IDs are not erased. The switches reflect the temporarily disabled state; the user can re-enable them manually when parked. On a later normal startup saved preferences are used again. Force-quits and system eviction can also leave interruption markers; these are not crash detection. Older builds do not have these markers.

Testing: Swift parser and shell syntax, not an Xcode build or device test. Test first when parked with BMS off, then with BMS on. If the app crashes, export the newest CarWithin .ips or JetsamEvent report (Settings > Privacy & Security > Analytics & Improvements > Analytics Data). Preserve the existing app and data; do not uninstall merely to troubleshoot.

</details>

#### STABILITY-BMS-RELEASE.md

<details>
<summary>展开历史说明全文</summary>

#### CarWithin 1.0.6 — 稳定输出、黄金锂电与原生视觉优化测试版

##### 基线和范围
基于 `CarWithin-1.0.6-StabilityRecovery.zip`。不恢复独立导航/高德/MapLibre、不更改原有车型通信协议及协商分辨率、默认帧率、码率或签名配置，不删除已有保护板设备和历史。版本号仍为 1.0.6，以便与本地构建配置兼容。包内不包含已签名 IPA 或用户私人签名材料。

##### 黄金锂电
依据用户提供的《huangjin-bms-live-read-protocol.md》2026-11-08 单台真机记录。原解析器已有 FF04/FF00 通道和 DD03/DD04 校验；不能从源代码确定本次未读取的具体原因。调整：
- FF04 优先、FF00 兼容；FF01 notify/indicate，FF02 Write Without Response；不发送认证、写参数、控制、MOS 指令。
- 已处于 connected 状态的设备直接发现服务；去重服务回调；等待订阅确认后至少 120ms，再在发送窗口可用时请求。
- 首读失败记录连接、GATT、订阅、写入、响应的真实状态；重新扫描再试一次，仍失败则显示明确错误并暂停自动重连。正常读取后短时断连仍进入退避恢复。旧连接释放超时提示重试，不无限显示连接中。
- DD03/DD04 每次一条在途请求，原 3 秒超时最多重发一次，连续分片允许有限宽限至 5 秒。校验错误、异常长度、非零状态拒绝发布。DD04 合并到下一帧 DD03，不延长基础数据有效期。
- 保护板选择入口、每板型记忆、重新连接/立即重试、实际读数核对后保存。添加逐串电压与 NTC 温度显示。黄金电流保留源符号，充放电方向未知，不计算功率。
- 如果仍不能读取，请停车，关闭黄金锂电官方 App 等其他连接方，再重新连接并导出 CarWithin 诊断日志。不要在骑行中操作。

##### 持续输出与稳定性
- 本机预览队列限制适用于关键帧，积压后按 GOP 恢复；浏览器音频采样率与 stream 参数转换前检查边界。
- 极核现代输出：源画面 3 秒无更新报告待恢复并按 2 秒间隔请求关键帧；直传 10 秒缺少完整图像时保留已协商连接，尝试现有转码路径。该逻辑不保证设备或网络断开时恢复；源画面停滞时可能保留最后一帧，不能当作实时导航依据。未改极核 6.2 历史协议。
- BMS UI 合并主线程刷新、延后合并表格高度更新，避免重复布局；告警状态独立于文字纳入卡片缓存键。保留上版崩溃恢复与视频参数集内存生命周期修复。

##### 原生视觉和品牌
保留 UIKit 原生设置、系统配色和 SF Symbols，在 BMS 卡片应用系统动态字体、等宽数字、连续圆角及协议字段能力过滤。品牌为原创 CW 几何符号，参考 ZEEHO 简洁锐利的线条、运动感，采用石墨黑、白与荧光黄绿；不是 ZEEHO 官方标识。`Branding/CarWithin.svg` 可编辑，1024×1024 AppIcon、BrandMark（关于页/启动）已替换。启动约 1.06 秒，支持减少动态效果，无假进度条。此版并非全部页面重新设计；未做真机截图验收。

##### 验证
- 全 App/Core/Tests Swift 源文件语法解析通过；构建脚本 bash 语法通过。
- Linux 单独编译真实 BMS 模块与测试（ANTBMS*, BMS*, Localization.swift；测试 ANTBMS*, BMS*, MultibrandBMSTests, HuangjinTests）：74 项通过。黄金真实分片、延迟、重试、坏校验/噪声后恢复及 1000 轮模拟通过。不是实体蓝牙测试。
- 原 6.2 历史快照与车型 ID 校验通过。
- 完整 Swift Package 在 Linux 因缺少 Apple CommonCrypto 不可编译；未进行 Xcode 15.2 编译、真机 CoreBluetooth、VideoToolbox、长时投屏或功耗测试。无此次闪退 .ips，不能承诺闪退已根治。

##### 编译和验收
在独立目录解压，`bash build_ipa.sh`，输出 `build/CarWithin-unsigned.ipa`，沿用本地正常签名安装流程和 Bundle ID。备份旧工程。增量包只适用于 StabilityRecovery 基线。首次启动如果上版安全恢复标记仍在，手动打开 BMS。
停车环境先测黄金：电池与 BMS → 选择保护板 → 黄金锂电 → 开启读取 → 连接设备 → 扫描并选择自己的设备 → 核对总压、电量、温度、单体，保存。再测 CarPlay 30 分钟、60 分钟及 2 小时；测试锁屏、短时断连、BMS 断连恢复。若崩溃，提供最近 CarWithin.ips 或 JetsamEvent.ips 和应用诊断日志。禁止把未更新的画面作为行驶依据。

</details>

#### SETTINGS-SIMPLIFICATION.md

<details>
<summary>展开历史说明全文</summary>

#### CarWithin 1.0.6 — BMS 单次选择与编码设置说明

基线：CarWithin-1.0.6-StableBMS.zip。保留此前 BLE 协议、解析、有限重试、视频队列和内存修复、Logo、启动动画及车型协议；不恢复独立导航。

- 外层选择保护板，点击蓝牙设备直接传入 `selectedFamily`，不再弹出二次板型选择。保留收到真实读数后核对并保存的步骤；广播推断或旧绑定不会覆盖本次明确选择。板型改错时取消添加并返回外层修改。
- 删除 CWLaunchRecovery 的启动标记、弹窗及自动暂停行为；BMS 与原有仪表自动启动按用户已保存的开关恢复。此项不再提供异常退出后自动隔离连接的保护；其他稳定性修复保留。旧版本若已经保存关闭开关，需手动打开一次。
- 极核 AE4i 编码设置显示实际目标平均码率、参数解释及诊断首帧的编码档位。自动码率计算函数由界面和实际转码共用，原数值保持不变：25/30/45/50/60 FPS 分别为 15/18/24/24/24 Mbit/s；手动设置覆盖自动值。自动不代表实时网络自适应。保持 Baseline/Main 两档和既有默认参数，不强制更换用户已保存的设置。AE4i 在此版本使用兼容转码而非 SEPlus 的直传分支。
- 推荐先停车测试 30 FPS / 自动(18 Mbit/s) / Baseline，再试 Main；若稳定再试 45 FPS / 24 Mbit/s / Main，出现黑屏或延迟回退。配置需停止会话后更改、重新连接。日志的实际发送帧率不是仪表面板实测帧率。

验证：Linux Swift 语法解析、自动码率算法回归、构建脚本及 ZIP 完整性。未进行 Xcode 编译、CoreBluetooth/VideoToolbox 或仪表长时实机测试。本次不宣称修复之前的闪退根因，也不宣称 Main 必然提升实际画质。

</details>

#### STARTUP-ANIMATION-FIX.md

<details>
<summary>展开历史说明全文</summary>

#### CarWithin 1.0.6 — 启动动画显示修复

基线：CarWithin-1.0.6-SingleBMSSelection.zip。

##### 改动
- 原版在 scene(_:willConnectTo:options:) 中开始约 1.06 秒的动画，可能被 iOS 启动画面覆盖。改为 sceneDidBecomeActive 后在主队列下一次执行时触发。
- 使用与当前 UIWindowScene 绑定的独立非 key、非交互品牌窗口，避免被主导航控制器的视图覆盖。不改变接收器的 key window。
- 保留现有 BrandMark、品牌颜色和 CarWithin 字样。常规动画约 2.04 秒（0.22 秒首帧、0.72 秒动效、0.85 秒完整标识停留、0.25 秒淡出）。减少动态效果时保留静态标识约 1.57 秒后淡出。
- 每次新建应用场景首次激活播放一次；普通后台回前台不重复。场景失去活动状态或断开时立即清理动画窗口，防止干扰投屏和系统弹窗。
- 无网络依赖、无阻塞等待、无额外权限。不修改 BMS、车型通信、投屏和编码配置。没有加入独立导航试验。

##### 验收
1. 使用 `bash build_ipa.sh` 编译安装；保持原 Bundle ID 及原有签名配置。
2. 停车后从应用切换器彻底退出 CarWithin，再点图标启动，检查 Logo、文字、黄绿色线条及淡出。
3. 返回桌面再进入（不终止进程），不应重播；减少动态效果打开时应能看到静态 Logo。
4. 播放期间切到后台，再返回，检查主页面是否正常、可操作。

验证：两个修改文件 Swift 前端语法解析、构建脚本 bash 语法检查、资源及工程引用检查、ZIP 完整性检查。Linux 不具备 UIKit/Xcode，无法实际编译、安装、验证显示时序或确认原问题唯一根因。

</details>

#### BMS-REGRESSION-RESULTS.txt

<details>
<summary>展开原始测试输出</summary>

```text
Building for debugging...
[0/13] Write sources
[2/13] Write swift-version--1BA0962812E73E12.txt
[4/25] Emitting module TDSCarKitCore
[5/28] Compiling TDSCarKitCore BMSJBDJK.swift
[6/28] Compiling TDSCarKitCore BMSLanbao.swift
[7/28] Compiling TDSCarKitCore BMSLuXing.swift
[8/28] Compiling TDSCarKitCore BMSExperience.swift
[9/28] Compiling TDSCarKitCore BMSFamily.swift
[10/28] Compiling TDSCarKitCore BMSFieldCapabilities.swift
[11/28] Compiling TDSCarKitCore BMSHuangjin.swift
[12/28] Compiling TDSCarKitCore BMSReadOnlyProtocol.swift
[13/28] Compiling TDSCarKitCore BMSYanYang.swift
[14/28] Compiling TDSCarKitCore Localization.swift
[15/28] Compiling TDSCarKitCore ANTBMSCardConfiguration.swift
[16/28] Compiling TDSCarKitCore ANTBMSProtocol.swift
[17/28] Compiling TDSCarKitCore ANTBMSRideRecords.swift
[18/28] Compiling TDSCarKitCore ANTBMSSessionStatistics.swift
[19/29] Wrapping AST for TDSCarKitCore for debugging
[21/36] Emitting module TDSCarKitCoreTests
[22/36] Compiling TDSCarKitCoreTests ANTBMSCardConfigurationTests.swift
[23/36] Compiling TDSCarKitCoreTests ANTBMSProtocolTests.swift
[24/36] Compiling TDSCarKitCoreTests ANTBMSRideRecordTests.swift
[25/36] Compiling TDSCarKitCoreTests ANTBMSSessionStatisticsTests.swift
[26/36] Compiling TDSCarKitCoreTests BMSLuXingTests.swift
[27/36] Compiling TDSCarKitCoreTests BMSRecordingCoverageTests.swift
[28/38] Compiling TDSCarKitCoreTests HuangjinTests.swift
[29/38] Compiling TDSCarKitCoreTests MultibrandBMSTests.swift
[30/39] /tmp/cw_bms_test/.build/x86_64-unknown-linux-gnu/debug/BMSRegressionPackageDiscoveredTests.derived/all-discovered-tests.swift
[31/39] Write sources
[32/39] Wrapping AST for TDSCarKitCoreTests for debugging
[34/42] Compiling BMSRegressionPackageDiscoveredTests all-discovered-tests.swift
[35/42] Compiling BMSRegressionPackageDiscoveredTests TDSCarKitCoreTests.swift
[36/42] Emitting module BMSRegressionPackageDiscoveredTests
[37/43] /tmp/cw_bms_test/.build/x86_64-unknown-linux-gnu/debug/BMSRegressionPackageTests.derived/runner.swift
[38/43] Write sources
[39/43] Wrapping AST for BMSRegressionPackageDiscoveredTests for debugging
[41/45] Compiling BMSRegressionPackageTests runner.swift
[42/45] Emitting module BMSRegressionPackageTests
[43/46] Wrapping AST for BMSRegressionPackageTests for debugging
[44/46] Write Objects.LinkFileList
[45/46] Linking BMSRegressionPackageTests.xctest
Build complete! (9.58s)
Test Suite 'All tests' started at 2026-11-28 14:02:44.362
Test Suite 'debug.xctest' started at 2026-11-28 14:02:44.363
Test Suite 'ANTBMSCardConfigurationTests' started at 2026-11-28 14:02:44.363
Test Case 'ANTBMSCardConfigurationTests.testCompactCardKeepsVoltageAndSpreadOnOneLine' started at 2026-11-28 14:02:44.363
Test Case 'ANTBMSCardConfigurationTests.testCompactCardKeepsVoltageAndSpreadOnOneLine' passed (0.002 seconds)
Test Case 'ANTBMSCardConfigurationTests.testCustomOrderIsRenderedAndSurvivesTogglingAndRestoring' started at 2026-11-28 14:02:44.365
Test Case 'ANTBMSCardConfigurationTests.testCustomOrderIsRenderedAndSurvivesTogglingAndRestoring' passed (0.101 seconds)
Test Case 'ANTBMSCardConfigurationTests.testExistingPositionsAndBackgroundSurviveUpgrade' started at 2026-11-28 14:02:44.466
Test Case 'ANTBMSCardConfigurationTests.testExistingPositionsAndBackgroundSurviveUpgrade' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testExistingUsersKeepAllSixMetricsInTwoLines' started at 2026-11-28 14:02:44.466
Test Case 'ANTBMSCardConfigurationTests.testExistingUsersKeepAllSixMetricsInTwoLines' passed (0.101 seconds)
Test Case 'ANTBMSCardConfigurationTests.testLastMetricCannotBeHiddenAndSelectionCanBeSavedAndRestored' started at 2026-11-28 14:02:44.567
Test Case 'ANTBMSCardConfigurationTests.testLastMetricCannotBeHiddenAndSelectionCanBeSavedAndRestored' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testMissingSensorsAreUnknownAndAlarmSurvivesFieldSelection' started at 2026-11-28 14:02:44.567
Test Case 'ANTBMSCardConfigurationTests.testMissingSensorsAreUnknownAndAlarmSurvivesFieldSelection' passed (0.0 seconds)
Test Case 'ANTBMSCardConfigurationTests.testSavedFieldsNormalizeDuplicatesAndUnknownValues' started at 2026-11-28 14:02:44.567
Test Case 'ANTBMSCardConfigurationTests.testSavedFieldsNormalizeDuplicatesAndUnknownValues' passed (0.0 seconds)
Test Suite 'ANTBMSCardConfigurationTests' passed at 2026-11-28 14:02:44.567
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.204 (0.204) seconds
Test Suite 'ANTBMSProtocolTests' started at 2026-11-28 14:02:44.568
Test Case 'ANTBMSProtocolTests.testCorruptCRCNoiseAndConcatenatedFramesResynchronize' started at 2026-11-28 14:02:44.568
Test Case 'ANTBMSProtocolTests.testCorruptCRCNoiseAndConcatenatedFramesResynchronize' passed (0.001 seconds)
Test Case 'ANTBMSProtocolTests.testEveryPossibleBLEFragmentBoundary' started at 2026-11-28 14:02:44.569
Test Case 'ANTBMSProtocolTests.testEveryPossibleBLEFragmentBoundary' passed (0.043 seconds)
Test Case 'ANTBMSProtocolTests.testInvalidSOCAndShortLayoutDoNotPublishReadings' started at 2026-11-28 14:02:44.612
Test Case 'ANTBMSProtocolTests.testInvalidSOCAndShortLayoutDoNotPublishReadings' passed (0.001 seconds)
Test Case 'ANTBMSProtocolTests.testNoiseBufferIsBounded' started at 2026-11-28 14:02:44.613
Test Case 'ANTBMSProtocolTests.testNoiseBufferIsBounded' passed (0.002 seconds)
Test Case 'ANTBMSProtocolTests.testOperatingStateBitsDoNotBecomeBatteryAlarms' started at 2026-11-28 14:02:44.615
Test Case 'ANTBMSProtocolTests.testOperatingStateBitsDoNotBecomeBatteryAlarms' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testQueryMatchesRecordedReadOnlyCommand' started at 2026-11-28 14:02:44.616
Test Case 'ANTBMSProtocolTests.testQueryMatchesRecordedReadOnlyCommand' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testRecordedFrameMatchesUpstreamDeviceReadings' started at 2026-11-28 14:02:44.616
Test Case 'ANTBMSProtocolTests.testRecordedFrameMatchesUpstreamDeviceReadings' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testSampleFreshnessUsesMonotonicAgeAndRejectsClockReversal' started at 2026-11-28 14:02:44.616
Test Case 'ANTBMSProtocolTests.testSampleFreshnessUsesMonotonicAgeAndRejectsClockReversal' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testSignedFieldsMissingSensorsAndCellFlags' started at 2026-11-28 14:02:44.617
Test Case 'ANTBMSProtocolTests.testSignedFieldsMissingSensorsAndCellFlags' passed (0.0 seconds)
Test Case 'ANTBMSProtocolTests.testWrongFunctionAddressRegisterAndTruncatedLayoutAreRejected' started at 2026-11-28 14:02:44.617
Test Case 'ANTBMSProtocolTests.testWrongFunctionAddressRegisterAndTruncatedLayoutAreRejected' passed (0.001 seconds)
Test Suite 'ANTBMSProtocolTests' passed at 2026-11-28 14:02:44.618
	 Executed 10 tests, with 0 failures (0 unexpected) in 0.05 (0.05) seconds
Test Suite 'ANTBMSRideRecordTests' started at 2026-11-28 14:02:44.618
Test Case 'ANTBMSRideRecordTests.testBMSFilterDistinguishesDevicesWithTheSameVehicleName' started at 2026-11-28 14:02:44.618
Test Case 'ANTBMSRideRecordTests.testBMSFilterDistinguishesDevicesWithTheSameVehicleName' passed (0.001 seconds)
Test Case 'ANTBMSRideRecordTests.testCheckpointsReplaceTheSameRecordAndCompletionKeepsIdentity' started at 2026-11-28 14:02:44.619
Test Case 'ANTBMSRideRecordTests.testCheckpointsReplaceTheSameRecordAndCompletionKeepsIdentity' passed (0.003 seconds)
Test Case 'ANTBMSRideRecordTests.testCurrentRecordIsNotPresentedAsAnInterruptedFragmentOrCompletedRide' started at 2026-11-28 14:02:44.622
Test Case 'ANTBMSRideRecordTests.testCurrentRecordIsNotPresentedAsAnInterruptedFragmentOrCompletedRide' passed (0.0 seconds)
Test Case 'ANTBMSRideRecordTests.testLegacyRecordWithoutDeviceOrVehicleFieldsRemainsReadable' started at 2026-11-28 14:02:44.622
Test Case 'ANTBMSRideRecordTests.testLegacyRecordWithoutDeviceOrVehicleFieldsRemainsReadable' passed (0.001 seconds)
Test Case 'ANTBMSRideRecordTests.testLocalDateFiltersIncludeTheBoundaryDayAndExcludeFutureDays' started at 2026-11-28 14:02:44.623
Test Case 'ANTBMSRideRecordTests.testLocalDateFiltersIncludeTheBoundaryDayAndExcludeFutureDays' passed (0.0 seconds)
Test Case 'ANTBMSRideRecordTests.testStoreRetainsTwentyMostRecentlySavedRecordsAndDeletesOnlyRequestedOne' started at 2026-11-28 14:02:44.623
Test Case 'ANTBMSRideRecordTests.testStoreRetainsTwentyMostRecentlySavedRecordsAndDeletesOnlyRequestedOne' passed (0.016 seconds)
Test Case 'ANTBMSRideRecordTests.testVehicleIdentitySurvivesRenameAndLegacyRecordsUseSavedName' started at 2026-11-28 14:02:44.639
Test Case 'ANTBMSRideRecordTests.testVehicleIdentitySurvivesRenameAndLegacyRecordsUseSavedName' passed (0.0 seconds)
Test Suite 'ANTBMSRideRecordTests' passed at 2026-11-28 14:02:44.639
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.021 (0.021) seconds
Test Suite 'ANTBMSSessionStatisticsTests' started at 2026-11-28 14:02:44.639
Test Case 'ANTBMSSessionStatisticsTests.testCSVIncludesIntervalExtremaAndOutageBoundaries' started at 2026-11-28 14:02:44.639
Test Case 'ANTBMSSessionStatisticsTests.testCSVIncludesIntervalExtremaAndOutageBoundaries' passed (0.001 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testDuplicatesStaleFramesClockReversalAndOutagesDoNotCountAsRidingTime' started at 2026-11-28 14:02:44.640
Test Case 'ANTBMSSessionStatisticsTests.testDuplicatesStaleFramesClockReversalAndOutagesDoNotCountAsRidingTime' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testEmptyCSVHasOnlyTheHeaderAndLongSessionsExportOnlyRetainedIntervals' started at 2026-11-28 14:02:44.640
Test Case 'ANTBMSSessionStatisticsTests.testEmptyCSVHasOnlyTheHeaderAndLongSessionsExportOnlyRetainedIntervals' passed (0.018 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testMissingSensorsStayUnknownInSummary' started at 2026-11-28 14:02:44.659
Test Case 'ANTBMSSessionStatisticsTests.testMissingSensorsStayUnknownInSummary' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testOldRecordRemainsReadableWithoutInventingLostExtrema' started at 2026-11-28 14:02:44.659
Test Case 'ANTBMSSessionStatisticsTests.testOldRecordRemainsReadableWithoutInventingLostExtrema' passed (0.001 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testOutageStartsNewSegmentEvenWhenItIsShorterThanOldPlotThreshold' started at 2026-11-28 14:02:44.661
Test Case 'ANTBMSSessionStatisticsTests.testOutageStartsNewSegmentEvenWhenItIsShorterThanOldPlotThreshold' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testShortVoltageSagBetweenFiveSecondSnapshotsIsPreserved' started at 2026-11-28 14:02:44.661
Test Case 'ANTBMSSessionStatisticsTests.testShortVoltageSagBetweenFiveSecondSnapshotsIsPreserved' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testStatisticsPreserveSocRangeAndSignedCurrentMagnitude' started at 2026-11-28 14:02:44.661
Test Case 'ANTBMSSessionStatisticsTests.testStatisticsPreserveSocRangeAndSignedCurrentMagnitude' passed (0.0 seconds)
Test Case 'ANTBMSSessionStatisticsTests.testTrendIsBoundedWithoutDiscardingWholeSessionStatistics' started at 2026-11-28 14:02:44.661
Test Case 'ANTBMSSessionStatisticsTests.testTrendIsBoundedWithoutDiscardingWholeSessionStatistics' passed (0.004 seconds)
Test Suite 'ANTBMSSessionStatisticsTests' passed at 2026-11-28 14:02:44.665
	 Executed 9 tests, with 0 failures (0 unexpected) in 0.025 (0.025) seconds
Test Suite 'BMSLuXingTests' started at 2026-11-28 14:02:44.665
Test Case 'BMSLuXingTests.testAuxiliaryMetadataCannotPublishOrReplaceVoltage' started at 2026-11-28 14:02:44.665
Test Case 'BMSLuXingTests.testAuxiliaryMetadataCannotPublishOrReplaceVoltage' passed (0.002 seconds)
Test Case 'BMSLuXingTests.testCRCFailureTruncationAndDuplicateDoNotRefresh' started at 2026-11-28 14:02:44.667
Test Case 'BMSLuXingTests.testCRCFailureTruncationAndDuplicateDoNotRefresh' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testEveryFragmentSplitAndNoiseRecovery' started at 2026-11-28 14:02:44.668
Test Case 'BMSLuXingTests.testEveryFragmentSplitAndNoiseRecovery' passed (0.034 seconds)
Test Case 'BMSLuXingTests.testFourExactReadRequestsAndWhitelist' started at 2026-11-28 14:02:44.702
Test Case 'BMSLuXingTests.testFourExactReadRequestsAndWhitelist' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testIdentificationChannelsAndSavedFamily' started at 2026-11-28 14:02:44.703
Test Case 'BMSLuXingTests.testIdentificationChannelsAndSavedFamily' passed (0.002 seconds)
Test Case 'BMSLuXingTests.testMismatchedBlockCannotCompletePendingRealtime' started at 2026-11-28 14:02:44.704
Test Case 'BMSLuXingTests.testMismatchedBlockCannotCompletePendingRealtime' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testMissingSentinelsClearPreviousFieldsAndKeepSlots' started at 2026-11-28 14:02:44.705
Test Case 'BMSLuXingTests.testMissingSentinelsClearPreviousFieldsAndKeepSlots' passed (0.0 seconds)
Test Case 'BMSLuXingTests.testOldAuxiliaryMetadataExpiresAndNewSessionHasNone' started at 2026-11-28 14:02:44.705
Test Case 'BMSLuXingTests.testOldAuxiliaryMetadataExpiresAndNewSessionHasNone' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testPublishedHardwareFrameAndCRC' started at 2026-11-28 14:02:44.707
Test Case 'BMSLuXingTests.testPublishedHardwareFrameAndCRC' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testSharedCapabilitiesStatisticsAndCSVUseMeterVoltage' started at 2026-11-28 14:02:44.707
Test Case 'BMSLuXingTests.testSharedCapabilitiesStatisticsAndCSVUseMeterVoltage' passed (0.001 seconds)
Test Case 'BMSLuXingTests.testSyntheticRealtimeUnitsDirectionCapacityAndCellIndices' started at 2026-11-28 14:02:44.708
Test Case 'BMSLuXingTests.testSyntheticRealtimeUnitsDirectionCapacityAndCellIndices' passed (0.0 seconds)
Test Case 'BMSLuXingTests.testTimeoutAndExceptionAdvancePastMissingOptionalBlocks' started at 2026-11-28 14:02:44.709
Test Case 'BMSLuXingTests.testTimeoutAndExceptionAdvancePastMissingOptionalBlocks' passed (0.0 seconds)
Test Case 'BMSLuXingTests.testUnsupportedLayoutAndAbsentTemperatureDoNotInventValues' started at 2026-11-28 14:02:44.709
Test Case 'BMSLuXingTests.testUnsupportedLayoutAndAbsentTemperatureDoNotInventValues' passed (0.002 seconds)
Test Case 'BMSLuXingTests.testZeroSOCAndCurrentStayValidAndInvalidSOCIsNotClamped' started at 2026-11-28 14:02:44.710
Test Case 'BMSLuXingTests.testZeroSOCAndCurrentStayValidAndInvalidSOCIsNotClamped' passed (0.001 seconds)
Test Suite 'BMSLuXingTests' passed at 2026-11-28 14:02:44.712
	 Executed 14 tests, with 0 failures (0 unexpected) in 0.047 (0.047) seconds
Test Suite 'BMSRecordingCoverageTests' started at 2026-11-28 14:02:44.712
Test Case 'BMSRecordingCoverageTests.testBackgroundGapIsDetectedWhenDataReturnsWithoutIntermediateTicks' started at 2026-11-28 14:02:44.712
Test Case 'BMSRecordingCoverageTests.testBackgroundGapIsDetectedWhenDataReturnsWithoutIntermediateTicks' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testContinuousDataCoverageUsesRecordingStartAndFinishTimes' started at 2026-11-28 14:02:44.712
Test Case 'BMSRecordingCoverageTests.testContinuousDataCoverageUsesRecordingStartAndFinishTimes' passed (0.201 seconds)
Test Case 'BMSRecordingCoverageTests.testDuplicateStaleAndReversedSamplesCannotImproveCoverage' started at 2026-11-28 14:02:44.912
Test Case 'BMSRecordingCoverageTests.testDuplicateStaleAndReversedSamplesCannotImproveCoverage' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testEmptyRecordingHasNoFakeCoverageAndCanStillTrackWaitTime' started at 2026-11-28 14:02:44.913
Test Case 'BMSRecordingCoverageTests.testEmptyRecordingHasNoFakeCoverageAndCanStillTrackWaitTime' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testInitialWaitingLowersCoverageWithoutInventingDisconnects' started at 2026-11-28 14:02:44.913
Test Case 'BMSRecordingCoverageTests.testInitialWaitingLowersCoverageWithoutInventingDisconnects' passed (0.0 seconds)
Test Case 'BMSRecordingCoverageTests.testNewCoverageRoundTripAndLegacyMissingCoverageRemainReadable' started at 2026-11-28 14:02:44.913
Test Case 'BMSRecordingCoverageTests.testNewCoverageRoundTripAndLegacyMissingCoverageRemainReadable' passed (0.101 seconds)
Test Case 'BMSRecordingCoverageTests.testOutageStartsAfterFreshnessWindowAndCountsOnceAcrossRepeatedTicks' started at 2026-11-28 14:02:45.014
Test Case 'BMSRecordingCoverageTests.testOutageStartsAfterFreshnessWindowAndCountsOnceAcrossRepeatedTicks' passed (0.0 seconds)
Test Suite 'BMSRecordingCoverageTests' passed at 2026-11-28 14:02:45.014
	 Executed 7 tests, with 0 failures (0 unexpected) in 0.302 (0.302) seconds
Test Suite 'HuangjinTests' started at 2026-11-28 14:02:45.014
Test Case 'HuangjinTests.testActualFrames' started at 2026-11-28 14:02:45.014
Test Case 'HuangjinTests.testActualFrames' passed (0.001 seconds)
Test Case 'HuangjinTests.testChecksumAndReadOnly' started at 2026-11-28 14:02:45.015
Test Case 'HuangjinTests.testChecksumAndReadOnly' passed (0.0 seconds)
Test Case 'HuangjinTests.testDelayedFragmentsAndRetry' started at 2026-11-28 14:02:45.015
Test Case 'HuangjinTests.testDelayedFragmentsAndRetry' passed (0.103 seconds)
Test Case 'HuangjinTests.testNoiseAndRepeatedCycles' started at 2026-11-28 14:02:45.119
Test Case 'HuangjinTests.testNoiseAndRepeatedCycles' passed (0.179 seconds)
Test Suite 'HuangjinTests' passed at 2026-11-28 14:02:45.297
	 Executed 4 tests, with 0 failures (0 unexpected) in 0.283 (0.283) seconds
Test Suite 'MultibrandBMSTests' started at 2026-11-28 14:02:45.297
Test Case 'MultibrandBMSTests.testBrandNamesAndWeakServiceHintsDoNotSelectANTForUnknownDevice' started at 2026-11-28 14:02:45.297
Test Case 'MultibrandBMSTests.testBrandNamesAndWeakServiceHintsDoNotSelectANTForUnknownDevice' passed (0.002 seconds)
Test Case 'MultibrandBMSTests.testEveryFamilyUsesItsOwnCardLabelAndMissingFieldsStayUnknown' started at 2026-11-28 14:02:45.299
Test Case 'MultibrandBMSTests.testEveryFamilyUsesItsOwnCardLabelAndMissingFieldsStayUnknown' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testHexCredentialsRejectUnicodeWithoutOutOfBoundsAccess' started at 2026-11-28 14:02:45.300
Test Case 'MultibrandBMSTests.testHexCredentialsRejectUnicodeWithoutOutOfBoundsAccess' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDOptionalDirectLoginOnlyUsesSuppliedPassword' started at 2026-11-28 14:02:45.300
Test Case 'MultibrandBMSTests.testJBDOptionalDirectLoginOnlyUsesSuppliedPassword' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDPublishedBasicFrameAndPayloadTerminatorAreDecoded' started at 2026-11-28 14:02:45.300
Test Case 'MultibrandBMSTests.testJBDPublishedBasicFrameAndPayloadTerminatorAreDecoded' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJBDRejectsCorruptionAndPreservesRealZeroSOCAndCurrent' started at 2026-11-28 14:02:45.301
Test Case 'MultibrandBMSTests.testJBDRejectsCorruptionAndPreservesRealZeroSOCAndCurrent' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testJK02Captured24And32CellLayoutsAndFragmentation' started at 2026-11-28 14:02:45.301
Test Case 'MultibrandBMSTests.testJK02Captured24And32CellLayoutsAndFragmentation' passed (0.005 seconds)
Test Case 'MultibrandBMSTests.testJK04CapturedFramesNeverInventCurrentSOCOrCapacity' started at 2026-11-28 14:02:45.306
Test Case 'MultibrandBMSTests.testJK04CapturedFramesNeverInventCurrentSOCOrCapacity' passed (0.002 seconds)
Test Case 'MultibrandBMSTests.testJKRejectsBadChecksumAndAmbiguousLayouts' started at 2026-11-28 14:02:45.308
Test Case 'MultibrandBMSTests.testJKRejectsBadChecksumAndAmbiguousLayouts' passed (0.002 seconds)
Test Case 'MultibrandBMSTests.testLanbaoSyntheticDualTablePreservesDeltaWithoutInventingCells' started at 2026-11-28 14:02:45.310
Test Case 'MultibrandBMSTests.testLanbaoSyntheticDualTablePreservesDeltaWithoutInventingCells' passed (0.001 seconds)
Test Case 'MultibrandBMSTests.testMalformedNoiseIsBoundedForAllParsers' started at 2026-11-28 14:02:45.310
Test Case 'MultibrandBMSTests.testMalformedNoiseIsBoundedForAllParsers' passed (0.039 seconds)
Test Case 'MultibrandBMSTests.testReadWhitelistAndSingleInFlightRequestForEverySupportedFamily' started at 2026-11-28 14:02:45.349
Test Case 'MultibrandBMSTests.testReadWhitelistAndSingleInFlightRequestForEverySupportedFamily' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testSupportedScopeAndExplicitFamilyOverrideStayStable' started at 2026-11-28 14:02:45.350
Test Case 'MultibrandBMSTests.testSupportedScopeAndExplicitFamilyOverrideStayStable' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testYanYangCapturedBFramesProduceKnownValues' started at 2026-11-28 14:02:45.350
Test Case 'MultibrandBMSTests.testYanYangCapturedBFramesProduceKnownValues' passed (0.001 seconds)
Test Case 'MultibrandBMSTests.testYanYangFallbackProbeAndAddressDiscoveryAreReadOnly' started at 2026-11-28 14:02:45.351
Test Case 'MultibrandBMSTests.testYanYangFallbackProbeAndAddressDiscoveryAreReadOnly' passed (0.0 seconds)
Test Case 'MultibrandBMSTests.testYanYangLegacyASyntheticDoesNotInventSOCOrCurrentDirection' started at 2026-11-28 14:02:45.351
Test Case 'MultibrandBMSTests.testYanYangLegacyASyntheticDoesNotInventSOCOrCurrentDirection' passed (0.0 seconds)
Test Suite 'MultibrandBMSTests' passed at 2026-11-28 14:02:45.351
	 Executed 16 tests, with 0 failures (0 unexpected) in 0.054 (0.054) seconds
Test Suite 'debug.xctest' passed at 2026-11-28 14:02:45.352
	 Executed 74 tests, with 0 failures (0 unexpected) in 0.987 (0.987) seconds
Test Suite 'All tests' passed at 2026-11-28 14:02:45.352
	 Executed 74 tests, with 0 failures (0 unexpected) in 0.987 (0.987) seconds
◇ Test run started.
↳ Testing Library Version: 6.2.1 (c9d57c83568b06d)
↳ Target Platform: x86_64-unknown-linux-gnu
✔ Test run with 0 tests in 0 suites passed after 0.001 seconds.
```

</details>

### 1.0.6.1 / Build 22 补充历史 ATT 专项报告

原独立诊断报告采用当时的拟定版本 1.0.6.4 / Build 22；随后按用户要求固定为 1.0.6.1。本节保留原报告，不改变实际发布编号。

#### CarWithin-1.0.6.4-BLE-ATT-DIAGNOSIS.md

<details>
<summary>展开历史说明全文</summary>

#### 1.0.6.4 黄金锂电 ATT 0x0A 专项修订

##### 证据与范围
- 基线是用户上传的 `CarWithin(20261201-001502).zip`，其中 Info.plist 与 CHANGELOG 显示 1.0.6.3 / Build 21。
- 对照 `BLE-MULTIBRAND/android/app/src/main/java/com/example/bletester/MainActivity.kt` 的 initJbd、subscribeNext、onDescriptorWrite，及 `ios/BLEInstrument/BluetoothManager.swift` 的 didDiscoverCharacteristicsFor、didUpdateNotificationStateFor。
- `BLE-MULTIBRAND/docs/huangjin-bms-live-read-protocol.txt` 记录单台设备 FF04/FF01/FF02 实测、DD03 52 字节、DD04 55 字节及分片。原始设备 UUID 为 CoreBluetooth UUID，并非 MAC。文档没有给出此次 iPhone 失败的 ATT 原始包，也没有给出当前 CCCD handle；不能认定具体固件缺陷。
- Android 通过 setCharacteristicNotification + CCCD write；iOS 通过 setNotifyValue。0x0A 仅在 CBATTErrorDomain 时等于 Attribute Not Found；注意 Find Information/Read By Type 的范围扫描结束也可能正常返回 0x0A，不能把任意抓包中的 0x0A 当作故障。关键是看失败请求 opcode、handle 范围和应用回调。

##### 变更
1. 黄金锂电仅发现 FF01/FF02，按 FF04 优先顺序串行查找服务。若 FF04 完整即选用；否则尝试已存在的 FF00。
2. 首次订阅前不额外调用 discoverDescriptors；350ms 后 setNotifyValue。第一次失败后单独发现描述符，收到回调后才允许第二次订阅。最多三次订阅、两轮首读重连；超时不叠加操作。
3. 若已订阅但无有效数据，断开后按原策略恢复，不切换未知通道。保持 read-only whitelist、无响应写入、单未完成请求以及完整帧校验。
4. 增加 GATT 特征发现、错误域/十六进制、描述符结果及有限 RX 分片日志。RX 仅前八个通知分片，每片最多 80 字节；注意导出日志前检查设备和电池数据。
5. 不修改解析算法、其他 BMS、CarPlay 或签名。保留本地资源的方式为在原工程覆盖增量包，不提供本地认证材料。

##### 真机验收步骤（停车状态）
1. 关闭其他连接该 BMS 的 Android/iOS 软件及仪表的 BMS 自动连接（若有），确保没有其他客户端占用。无需改变电池参数或断开动力电池线路。
2. 在同一 iPhone 上使用独立 BLE 工具（例如 nRF Connect 或工程自带 BLEInstrument iOS）扫描同一设备，发现 FF04/FF01/FF02；检查 FF01 Notify/2902 并开启通知。记录订阅回调是否成功。只有成功后，才发送 FF02 无响应写入 `DD A5 03 00 FF FD 77`，接收完整数据后再查询 `DD A5 04 00 FF FC 77`。不要发送其他命令。
3. 独立工具失败：保留其日志，在系统设置关闭再开启蓝牙、重启手机后再次测试；有配对记录可尝试忽略设备（仅该设备），不能保证清除 iOS GATT 缓存。可在另一 iPhone 对比。若全部失败但 Android 正常，需要外围设备厂商或 ATT 抓包定位；不要盲写 CCCD 或使用私有 API。
4. 独立工具成功但 CarWithin 失败：导出 CarWithin 诊断日志，包含实际 GATT 服务、特征、第一次订阅、描述符发现、后续订阅和 TX/RX。与独立工具对比。
5. 若 CarWithin 成功，检查 DD03/DD04 的数据、24 串单体和连续读取；再测试 CarPlay 并行运行。实测前不能宣称已修复。

##### 本次执行的检查
- Swift frontend parse：修改的 ANTBMSClient.swift 通过（不是 Apple SDK 类型检查）。
- Tools/test_bms.sh：74 项测试通过，0 失败；仅纯 Swift 协议与统计回归，不覆盖 CoreBluetooth 实机订阅。
- Tools/check_release.py：1.0.6.4 / Build 22 一致。
- build_ipa.sh Bash 语法检查通过。
- 尚未执行 Xcode 构建、签名、IPA 安装或 ATT 抓包。

</details>

### 凯越仪表较早实验测试记录

较新的实车验收和现行测试步骤仍见 [凯越仪表实验测试](docs/凯越仪表实验测试.md)。以下为原压缩包重复路径中的较早文档。

#### 凯越仪表实验测试（历史稿）.md

<details>
<summary>展开历史说明全文</summary>

#### 凯越仪表（实验）测试

##### 当前实现

2026-11-27 新增独立 `koveInstrument` Profile，菜单显示“凯越仪表（实验）”，放在 625X 附近。旧模式编号不变，原 625X 继续使用 Yunmo。新路径基于凯越 Android App 1.1.7 的 Erya 协议分析，尚无实车通过记录，不按车型名称宣称兼容。

实现：独立控制/画面 TCP，OK 尺寸协商，开始请求重发，JPEG 时间戳封包，ACK 单帧许可、只采样最新画面，12 秒心跳/ACK 超时及停止唤醒。只接受明确的 JPEG 420；H.264、422 和其他参数明确报错，避免发送错误编码。发送目标上限 10 FPS，实际速度受仪表 ACK 限制。

##### 发给测试者

1. 车辆停稳，打开仪表互联页面；先确认官方凯越 App 能连接和投屏，记录车型、仪表型号及固件版本。
2. 退出官方 App 的投屏连接，让 iPhone 手动加入同一仪表 Wi-Fi。
3. CarWithin 选择“凯越仪表（实验）”。在连接设置中填写仪表 IP；IP 留空只尝试当前网段的 `.1`，不是扫描发现。画面 TCP 默认 **11111**，控制 TCP 默认 **11113**，仪表二维码提供其他值时按二维码填写。
4. 核对 CarWithin 的 Wi-Fi 预设，先前台启动 CarPlay。观察手机预览与仪表画面是否分别出现，再检查比例、颜色和延迟。
5. 停止后重新连接一次，再测试断开 Wi-Fi 后重新加入并启动。
6. 成功或失败都导出诊断日志，附上车型、仪表固件、测试时间、官方 App 是否成功、手机预览是否有画面。涉及 Wi-Fi 密码的二维码只私下提供，公开反馈先遮挡。

目前不包含蓝牙配网、扫码、车把按键与触控回传。仪表若不支持 iPhone 手动加入 Wi-Fi，此路径尚不能解决配网问题。失败不代表所有凯越仪表不兼容，也不建议反复尝试其他升级端口。

##### 诊断阶段

- `Erya control TCP/connected`：控制端口连接；失败先核对 IP、端口、Wi-Fi 和官方 App 是否占用。
- `Erya video TCP`：开始画面端口连接。
- `start request/awaiting OK`：请求已发送，等待仪表尺寸/编码回复。
- `negotiated`：已经收到有效尺寸与 JPEG 420 参数。
- `JPEG sent frame=1`：已收到发送许可，首帧已经写入 TCP；仍不等于仪表已显示。
- 首帧后等待 ACK 超时：需结合仪表画面与后续日志判断接收情况。

日志只记录端点、协商尺寸/编码、发送帧数和长度，不记录原始控制 JSON、密码或 JPEG 内容。

##### 验证与交付状态

`Tools/test_motorcycle.sh` 包含 Erya 独立字节样例、控制大端长度、分段 OK 响应、畸形长度和尺寸拒绝，以及真实本机双 TCP 的协商、ACK 背压、单帧许可与停止唤醒；同时运行原 Yunmo/ThinkerRide 回归。本轮上述模拟及原协议回归通过，iOS arm64 Release 无签名构建通过。模拟仪表验证不能代替车辆验收。

本轮保持 Info.plist 版本号和构建号不变；仅本地实现，没有安装到手机、分发 IPA、推送或公开发布。编译和测试日志放在 `.local/kove-erya-profile-20261127/`。

##### 2026-11-27 测试日志复核（14:53–14:55）

`CarWithin-diagnostics(4)/(6).txt` 大量内容是此前累计历史，不能当作本轮重复独立故障。最新测试：

- 14:53:52：Erya 控制11113被拒绝。
- 14:54:06、14:54:25：11113建立，11111返回errno61（连接拒绝）；没有开始请求、OK尺寸或JPEG发送记录。说明失败发生在画面TCP建立阶段；不能用调整JPEG质量/校验或降低帧率解释。
- 14:55:12：Yunmo8200连接成功；14:55:21显示modeConfirmed=false、dimensions=missing，没有RX命令日志。该次是无有效协商回复，并非新一次校验失败。此前“校验失败”属于累计历史。
- 同期CarPlay已完成控制握手，视频TCP建立、数据送入显示层，截图亦有手机预览。此前本机CarPlay回连问题在本轮已不再是主要阻塞。

本轮优化：Erya控制/画面端口仅对明确的连接拒绝做最多3次短暂重试，保留原端口，不扫描或试发升级协议；最终错误指明通道、端口及需核对的条件。控制消息只记录白名单事件名，不记录原始JSON。TCP测试增加“控制建立后仪表延迟开放画面端口”场景，验证重试后仍能完成协商与ACK发送。

仍未确定：11111是否该车真实端口、仪表互联是否需额外准备步骤、官方App是否占用、该625X固件是否属于Erya或Yunmo。11113能连接只证明端口开放，不能证明Erya身份；8200亦同。下次需该车二维码IP/port1/port2和官方App成功连接证据，最好抓取官方首段流量。尚不以本轮重试改进宣称实车修复。

##### 仪表二维码补充证据

用户随后提供真实仪表照片，Core Image 与 Vision 均解码一致。二维码为凯越链接，连接参数 `name=AP`、`IP=192.168.4.1`、`port1=8200`，未提供 `port2`；SSID为KY_ADV前缀且与测试截图对应。密码、key及完整设备标识仅限私有材料，不在报告中展开。

这纠正了对默认11111适用性的假设：该车二维码明确指定port1为8200，下一次Erya测试应将画面端口改为8200。控制端口11113只是当前默认且曾TCP建立，二维码没有确认它。二维码本身不能确认8200接受AA BB CC还是FE协议，也不能从key字段存在推断必需鉴权。此前“8200出现在升级服务”的静态证据不排除它同时用于该仪表投屏，不应再据此怀疑8200不是该车投屏端口。

</details>

