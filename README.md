# GPT Image Studio

基于 Flutter 与 Material Design 3 的 Android 应用，接入 GPT Image API，提供文生图与图像编辑。支持自定义应用背景图与高斯模糊、模型与提供商选择，以及完整的请求参数配置。

- 界面图标统一使用 Material Symbols（`material_symbols_icons` 4.2960.0）。
- 内置 8 个 GPT Image 2 / 2.5 / 2.6 模型 ID，切换模型时自动收敛不适用的参数。
- 配置、参数与历史记录保存在本机（SharedPreferences + 应用私有目录）。

---

## 一、编写前已核实的信息（2026-11-07）

以下事实在动手编码前从 OpenAI 官方文档逐条核对，代码中的枚举、默认值与校验规则均据此实现。

### 官方来源

| 文档 | 地址 |
| --- | --- |
| Create image（生成端点参考） | `developers.openai.com/api/reference/resources/images/methods/generate` |
| Create image edit（编辑端点参考） | `developers.openai.com/api/reference/resources/images/methods/edit` |
| Image generation guide（指南） | `developers.openai.com/api/docs/guides/image-generation` |
| GPT-Image-2.6 Sunburst 模型页 | `developers.openai.com/api/docs/models/gpt-image-2.6-sunburst` |
| 模型目录 | `developers.openai.com/api/docs/models` |

### 模型清单（generate 端点 `ImageModel` 枚举）

| 系列 | 模型 ID | 说明 |
| --- | --- | --- |
| 2 | `gpt-image-2` | 默认快照 `gpt-image-2-2026-04-21` |
| 2 | `gpt-image-2-2026-04-21` | 固定快照 |
| 2.5 | `gpt-image-2.5-sunburst` | 编辑精度最高，默认快照 `-2026-09-08` |
| 2.5 | `gpt-image-2.5-sunburst-2026-09-08` | 固定快照 |
| 2.5 | `gpt-image-2.5-flare` | 快速日常生图，默认快照 `-2026-09-08` |
| 2.5 | `gpt-image-2.5-flare-2026-09-08` | 固定快照 |
| 2.6 | `gpt-image-2.6-sunburst` | 2026-11-04 发布，精细视觉制作 |
| 2.6 | `gpt-image-2.6-flare` | 2026-11-04 发布，快速迭代 |

> `gpt-image-1` 已于 2026-10-23 下线；`gpt-image-1.5` / `gpt-image-1-mini` 属于旧系列，按需求不纳入。

### 端点与请求格式

- 生图：`POST /v1/images/generations`，`application/json`。
- 编辑：`POST /v1/images/edits`，官方同时给出两种形式：
  - `multipart/form-data`：`image[]`（可多张）、`mask`、`markup` 作为文件 part，其余为标量字段；
  - `application/json`：`images: [{image_url: 数据URL 或 URL 或 file_id}]`，最多 16 张；`mask` / `markup` 为对象。
  - **应用默认使用 multipart**（兼容性最好），可在「设置」中切换为 JSON（base64 data URL）。
- **GPT Image 模型始终返回 `data[].b64_json`**（base64 编码），`response_format` / `style` 为旧版遗留参数，默认不发送。

### 全量参数（应用已全部暴露）

| 参数 | 取值 / 约束 | 备注 |
| --- | --- | --- |
| `model` | 上述 8 个 ID | Azure 部署模式不发送 |
| `prompt` | 最长 32000 字符 | 必填 |
| `n` | 1–10，默认 1 | SVG 要求 `n=1` |
| `size` | `auto`、`1024x1024`、`1536x1024`、`1024x1536`，或任意 `WIDTHxHEIGHT` | 自定义需宽高为 16 倍数、比例 1:3–3:1、单边 ≤3840、总像素 655,360–8,294,400；>2560x1440 为实验性 |
| `quality` | `auto`(默认)/`low`/`medium`/`high`/`xhigh`/`max` | `xhigh`/`max` **仅 2.5 系列**；`standard`/`hd` 为旧版 |
| `background` | `auto`(默认)/`opaque`/`transparent` | 透明背景要求 `png` 或 `webp` |
| `output_format` | `png`(默认)/`webp`/`jpeg`/`gif`/`svg` | GIF 与 SVG 为 2.6 新增能力；SVG 仅生成端点 |
| `output_compression` | 0–100，默认 100 | 仅 `jpeg` / `webp` |
| `moderation` | `auto`(默认)/`low` | |
| `complexity` | `low`/`medium`/`high`，省略用模型默认（2.6 默认 `high`） | 2.6 新增，与 `quality` 独立，不额外收费 |
| `frame_count` | 2–16，默认 9 | 仅 `output_format=gif` |
| `frame_duration_ms` | ≥20，默认 200，按 10ms 取整 | 仅 GIF |
| `partial_images` | 0–3，默认 0 | 配合流式 |
| `stream` | 布尔，默认 false | SSE：`image_generation.partial_image` / `.completed` |
| `safety_identifier` | ≤128 字符 | 推荐替代废弃的 `user` |
| `svg` | `{ model, reasoning.effort }` | `effort`: none/minimal/low/medium/high/xhigh/max |
| `response_format` | `url` / `b64_json` | 遗留，默认不发送 |
| `style` | `vivid` / `natural` | 遗留，默认不发送 |
| `user` | 字符串 | 已弃用，默认不发送 |
| `images[]` | 1–16 张 | **编辑端点** |
| `mask` | 同尺寸、含 alpha 通道的 PNG，<50MB | **编辑端点**，不可与 `markup` 同用 |
| `markup` | 同尺寸透明 PNG 标记层 | **编辑端点**，2.5 / 2.6 支持，不可与 `mask` 同用 |
| `input_fidelity` | `high` / `low` | 仅旧版模型；GPT Image 2 系列省略 |

### 已核实的能力边界

- 透明背景：`gpt-image-2` 为 preview；使用 `transparent` 时输出必须是 `png` 或 `webp`。
- SVG：需 `n=1`，不支持 streaming / partial_images / output_compression；**编辑端点不支持 SVG 输出**（指南），返回的 b64 解码后为 UTF-8 XML。
- GIF：两端点均可，2–16 帧、单帧 20–2000ms（参考页下限 20），不支持流式 / partial_images / masks / 自定义压缩。
- `input_fidelity` 对 `gpt-image-2` 应省略（模型自动高保真处理输入图）。
- 常见错误：`error.type = image_generation_user_error`、`error.code = moderation_blocked`（不应自动重试）；复杂提示词延迟最长约 2 分钟。
- 计费按 token（文本输入 $5 / 1M，图片输入 $8 / 1M，图片输出 $30 / 1M，2/2.5/2.6 同价，仅作说明）。

### 提供商接入方式

| 提供商 | 端点 | 鉴权 |
| --- | --- | --- |
| OpenAI 官方 | `https://api.openai.com/v1/images/{generations,edits}` | `Authorization: Bearer <key>`，可选 `OpenAI-Organization` |
| Azure OpenAI | `https://{resource}.openai.azure.com/openai/deployments/{deployment}/images/{generations,edits}?api-version={version}` | `api-key: <key>`；**不发送 model 字段**（由部署名决定） |
| 自定义 / 中转 | `{BaseURL}/images/{generations,edits}` | `Authorization: Bearer <key>`，可加自定义请求头 |

---

## 二、界面与功能

| 页面 | 功能 |
| --- | --- |
| 生成 | 提示词输入、全量参数面板、流式部分图预览、结果预览 / 全屏查看 / 保存到相册 / 复制 Base64 或 SVG 源码 |
| 编辑 | 最多 16 张原图/参考图、遮罩 `mask`、标记层 `markup`、全量参数、结果处理 |
| 画廊 | 本地历史记录，按格式区分（含 SVG 文本预览）、保存到相册、删除 |
| 设置 | 提供商与凭据、端点预览、明暗模式、8 种种子色、背景图选择、模糊强度与遮罩浓度 |

背景实现：`MaterialApp.builder` 中挂一层 `BackgroundLayer`，底层为 M3 `surface`，其上叠加用户所选图片（经 `ImageFiltered` + `ui.ImageFilter.blur` 高斯模糊），再叠加随明暗模式切换的黑白半透明遮罩，保证文字可读性。所有页面 `Scaffold` 背景透明。

动效由 `widgets/motion.dart` 统一提供：导航页淡入切换、卡片交错入场、模糊与遮罩数值平滑插值、背景图淡入、请求中旋转指示、结果与状态淡入、全屏预览缩放转场。位移与时长都保持克制，且仅在需要时挂载持续动画。

---

## 三、构建

环境：Flutter 3.47.9（Dart 3.13.7）或更高，Android SDK platform 36 / build-tools 36。

`path_provider_android` 与 `shared_preferences_android` 依赖 `package:jni`，需编译少量 JNI 原生代码，因此首次构建还需要 NDK `28.2.13676358`（与 `flutter.ndkVersion` 一致）与 CMake `3.22.1`：

```bash
sdkmanager "platforms;android-36" "build-tools;36.0.0" \
  "ndk;28.2.13676358" "cmake;3.22.1"
```

```bash
flutter pub get
flutter analyze
flutter test

# 默认：三个现代 ABI 的通用包
flutter build apk --release

# 最小单包：arm64-v8a（覆盖绝大多数现役 Android 设备）
flutter build apk --release \
  --target-platform android-arm64 \
  --android-project-arg=targetAbi=arm64-v8a \
  --split-debug-info=build/symbols --obfuscate
```

> **ABI 兼容性**：AGP 9 会为 `externalNativeBuild` 遍历含已废弃 `armeabi` 的 ABI 列表，而 NDK r28 已移除该 ABI；`package:jni` 未声明 `abiFilters`，会令 CMake 配置直接报错（`armeabi is no longer supported`）。`android/build.gradle.kts` 为所有 Android 子模块统一注入 `abiFilters`，默认 `[armeabi-v7a, arm64-v8a, x86_64]`，可用 Gradle 属性 `-PtargetAbi`（或 `TARGET_ABI` 环境变量）覆盖为单个架构。`--target-platform` 仅作用于 `:app`，无法覆盖独立的 `:jni` 模块，故必须在根 Gradle 配置中处理。

> **体积**：debug 包约 169 MB，其中大头是 JIT 内核快照（约 112 MB）、三套带调试符号的 `libflutter.so`（约 107 MB）与 Vulkan 验证层（约 15 MB），且原生库未压缩。改为 release + 单一目标架构 + Dart 符号分离后，交付包降至约 18 MB（引擎与 Dart AOT 仅 arm64-v8a，另有依赖自带的极小兼容库）。若需其它架构，去掉 `-PtargetAbi` 并指定对应 `--target-platform` 重新构建即可。

> Android 端已在 `android/app/src/main/AndroidManifest.xml` 声明 `INTERNET`、`READ_MEDIA_IMAGES` 权限并允许明文流量（`usesCleartextTraffic`），以支持自定义 HTTP 中转地址。发布前请在 `android/app/build.gradle.kts` 配置正式签名。

**自行构建注意事项**

- 工具链：Flutter 3.47.9 / Dart 3.13.7，Java 20；Gradle 与 AGP 由 `android/gradle/wrapper` 固定，勿用系统 Gradle 覆盖。
- 原生依赖：`path_provider_android` / `shared_preferences_android` 会拉入 `package:jni`，必须安装 NDK 28.2.13676358 与 CMake 3.22.1，否则 CMake 配置阶段失败。
- ABI：根 `android/build.gradle.kts` 已给所有子模块注入 `abiFilters`；构建单架构包时 `--target-platform` 与 `--android-project-arg=targetAbi=...` 要同时给出，前者只作用于 `:app`，后者负责 `:jni`。不要用 NDK r28 不支持的 `armeabi`。
- Gradle 全局脚本：不要在 `~/.gradle/init.gradle` 里配置仓库，Gradle 9 的 settings 仓库模式会与之冲突。
- 签名与网络：交付 APK 为 debug key 签名，正式发布需配置 `signingConfigs`；`usesCleartextTraffic` 是为自定义 HTTP 中转开启，生产环境建议改 HTTPS 并关闭。
- 密钥：API Key 仅在应用「设置」页填写并保存在本机，不要写进源码或提交到仓库。

首次使用请在「设置」中填写 API Key（并选择提供商），随后回到「生成」页填写提示词即可。

本项目已通过 `flutter analyze`（0 问题）、`flutter test`（23 项用例全部通过）与 release APK 构建。

---

## 四、工程结构

```
lib/
├── main.dart                    入口
├── app.dart                     MaterialApp / 主题 / 本地化 / 背景层挂载
├── models/
│   ├── constants.dart           核实过的模型清单与全量枚举、尺寸校验
│   ├── provider.dart            提供商 URL 与鉴权头构造
│   ├── request_params.dart      统一请求参数 + 序列化 + 校验
│   └── api_result.dart          响应 / 结果图 / 画廊记录
├── services/
│   ├── api_service.dart         HTTP：JSON / multipart / SSE / 错误解析
│   ├── settings_service.dart    持久化
│   └── storage_service.dart     文件与相册
├── state/app_state.dart         ChangeNotifier 全局状态
├── theme/app_theme.dart         M3 主题
├── widgets/                     卡片、参数控件、结果视图、背景层、动效、图片选择
│   └── motion.dart              统一动效组件（交错入场 / 状态切换 / 旋转指示）
└── screens/                     生成 / 编辑 / 画廊 / 设置
```

`RequestParams` 由生成页与编辑页共用一份参数面板，避免两边参数不一致；模型切换时会自动清理不适用的 `quality` 取值，并对模型/格式能力给出非阻断提示。

---

## 五、交付物

| 文件 | 说明 |
| --- | --- |
| `GPT-Image-Studio-release.apk` | arm64-v8a 单架构 release 安装包（体积最小） |
| `GPT-Image-Studio-source.zip` | 完整源码（ZIP 格式），不含 `build/`、`.dart_tool/` 等生成物 |
| `GPT-Image-Studio-source.tar.zst` | 同一份完整源码（Zstandard 格式，体积更小） |
