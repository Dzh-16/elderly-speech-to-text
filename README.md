# 语音转文字助手 — 面向听力障碍老人的实时语音转文字 App

## 项目介绍

一款专为听力障碍/听力下降老人设计的实时语音转文字应用。

**主要场景**：老人听不清别人说话时，打开 App，把手机放在对方面前，App 实时将对方说的话转成大号文字显示出来。

设计原则：
- 极简 UI，老人友好，一键操作
- 大字幕显示，支持字体缩放
- 支持离线和在线两种识别模式
- 注重隐私，默认不保存任何数据

## 功能列表

- [x] 实时语音转文字（Mock 版本，待接入真实 ASR）
- [x] 离线识别模式（占位实现，待接入 sherpa-onnx / whisper.cpp）
- [x] 在线识别模式（占位实现，待接入云端 API）
- [x] 识别模式切换（设置页）
- [x] 一键放大/缩小字体（24sp - 72sp）
- [x] 实时滚动显示转写结果
- [x] 开始 / 暂停 / 清空文字
- [x] 识别状态指示（闪烁动画）
- [x] 中文普通话优先，英文预留
- [x] 隐私说明
- [x] 麦克风权限管理

## 技术栈

| 技术 | 说明 |
|------|------|
| Flutter 3.x | 跨平台 UI 框架 |
| Dart 3.x | 编程语言 |
| provider | 状态管理 |
| permission_handler | 权限管理 |
| record | 音频录制 |
| flutter_secure_storage | 安全存储 API Key |

## 运行步骤

### 前提条件

1. 安装 Flutter SDK（3.1.0 或更高版本）
2. 安装 Android Studio 或 VS Code
3. 配置 Android 模拟器或连接真机

### 1. 克隆项目

```bash
cd elderly-speech-to-text
```

### 2. 安装依赖

```bash
flutter pub get
```

### 3. 配置 API Key（可选，仅在线模式需要）

复制环境变量示例文件：

```bash
cp .env.example .env
```

编辑 `.env` 文件，填入你的云端 API Key：

```
ONLINE_ASR_API_KEY=你的API_Key
ONLINE_ASR_API_URL=https://your-asr-api-endpoint
ONLINE_ASR_PROVIDER=baidu
```

> `.env` 文件已在 `.gitignore` 中，不会被提交到代码仓库。

也可以通过编译参数传入（推荐）：

```bash
flutter run --dart-define=ONLINE_ASR_API_KEY=你的API_Key
```

### 4. 运行

```bash
# Android
flutter run

# 或指定设备
flutter devices          # 列出可用设备
flutter run -d <device_id>
```

## 项目结构

```
lib/
├── main.dart                              # 应用入口
├── app.dart                               # MaterialApp 配置
├── pages/
│   ├── home_page.dart                     # 主页面（转写显示 + 控制）
│   └── settings_page.dart                 # 设置页面
├── services/
│   ├── speech_recognition_service.dart    # 识别服务抽象接口
│   ├── offline_speech_service.dart        # 离线识别（占位）
│   ├── online_speech_service.dart         # 在线识别（占位）
│   └── audio_capture_service.dart         # 音频采集服务
├── models/
│   ├── transcript_segment.dart           # 转写文本片段模型
│   └── recognition_mode.dart             # 识别模式 / 语言枚举
├── widgets/
│   ├── large_text_display.dart           # 大字幕显示组件
│   ├── control_buttons.dart              # 控制按钮栏
│   └── mode_indicator.dart               # 模式指示器
└── utils/
    ├── permission_helper.dart            # 权限辅助工具
    └── app_config.dart                   # 应用配置管理
```

## Android 权限说明

应用需要以下权限：

| 权限 | 用途 | 必需 |
|------|------|------|
| `RECORD_AUDIO` | 录制音频进行语音识别 | 是 |
| `INTERNET` | 在线模式调用云端 API | 在线模式需要 |

已在 `android/app/src/main/AndroidManifest.xml` 中声明。

首次启动时会弹窗请求麦克风权限，用户需点击「允许」。

## 在线 API 配置方法

### 百度语音识别（已实现）

1. 注册 [百度智能云](https://console.bce.baidu.com/)
2. 创建应用 → 语音识别 → 获取 **API Key** 和 **Secret Key**
3. 通过编译参数运行：

```bash
flutter run -d windows \
  --dart-define=ONLINE_ASR_API_KEY=你的API_Key \
  --dart-define=ONLINE_ASR_API_SECRET=你的Secret_Key
```

App 启动后：设置 → 在线识别 → 保存并返回 → 点击开始 → 同意隐私提示 → 开始语音转文字。

> 在线模式下，语音以 3 秒片段上传到百度云端处理，返回识别文字。首次使用会自动获取 access_token（有效期 30 天）。

### 扩展其他 API（预留）

- **科大讯飞**：注册 [讯飞开放平台](https://www.xfyun.cn/) → 获取 AppID/APIKey/APISecret
- **阿里云**：开通智能语音交互 → 获取 AccessKey
- **Azure**：创建 Speech 资源 → 获取 Key 和 Region
- **自定义 API**：实现 `OnlineSpeechService` 中的 `_recognizeChunk()` 方法即可

## 离线 ASR 模型接入（sherpa-onnx）

项目已集成 [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) 离线语音识别引擎。sherpa-onnx 是一个支持多平台的流式 ASR 引擎，基于 ONNX Runtime，运行完全离线。

### 已完成的集成工作

- [x] `sherpa_onnx` 依赖已添加到 `pubspec.yaml`
- [x] `OfflineSpeechService` 已实现完整的 sherpa-onnx 调用链
- [x] PCM 音频流自动送入识别引擎，实时输出转写文本
- [x] 平台自动检测：Native 平台使用真实 sherpa-onnx，Web 自动回退 mock
- [x] 模型缺失时给出友好错误提示

### 模型下载

本项目使用 **中英双语 zipformer** 模型：

| 模型名 | 大小 | 说明 |
|--------|------|------|
| `sherpa-onnx-streaming-zipformer-bilingual-zh-en-2023-02-20` | ~50MB | 中文 + 英文，流式识别 |

下载地址：[sherpa-onnx ASR Models Releases](https://github.com/k2-fsa/sherpa-onnx/releases/tag/asr-models)

下载后解压，将以下 4 个文件放入 `assets/models/sherpa-onnx-streaming-zipformer-bilingual-zh-en-2023-02-20/`：

```
assets/models/
  sherpa-onnx-streaming-zipformer-bilingual-zh-en-2023-02-20/
    encoder-epoch-99-avg-1.int8.onnx
    decoder-epoch-99-avg-1.onnx
    joiner-epoch-99-avg-1.onnx
    tokens.txt
```

### 模型放置后运行

模型就位后，直接运行即可：

```bash
flutter run -d android    # Android 真机
flutter run -d windows    # Windows 桌面
```

首次启动时，App 会将模型从 assets 复制到应用目录。后续启动直接使用缓存。

### 没有模型时的行为

如果模型文件缺失：
- **Native 平台**（Android/Windows）：点击「开始」后会显示红色错误提示："离线模型未安装"，引导用户下载模型
- **Web 平台**：自动显示 mock 提示文本

### 后续可选的模型

| 模型 | 语言 | 特点 |
|------|------|------|
| `icefall-asr-zipformer-streaming-wenetspeech-20230615` | 纯中文 | WenetSpeech 训练，中文更准 |
| `sherpa-onnx-streaming-zipformer-en-2023-06-26` | 纯英文 | 英文专用 |
| SenseVoice 系列 | 多语言 | 非流式，支持语种检测 |

切换模型只需修改 `OfflineSpeechService` 中的 `_modelDirName` 常量。

## 隐私与安全

- **离线模式**：语音在设备本地处理，不会上传到任何服务器
- **在线模式**：语音会发送到配置的云端 API 进行识别
- **数据保存**：默认不保存录音和转写文本，可在设置中手动开启
- **API Key**：通过 `.env` 文件或编译参数配置，不包含在代码中

## 后续开发 TODO

### 高优先级
- [x] 接入真实离线 ASR 引擎（sherpa-onnx）
- [x] 实现 AudioCaptureService 的真实录音功能
- [x] 接入真实在线 ASR API（百度语音识别）
- [ ] 支持横屏模式优化

### 中优先级
- [ ] 支持英文识别
- [ ] 添加转写历史记录页面
- [ ] 支持方言识别（粤语、四川话等）
- [ ] 添加振动/闪光提示（有人开始说话时）
- [ ] 支持蓝牙耳机麦克风

### 低优先级
- [ ] 扩展 iOS 平台支持
- [ ] 添加主题切换（深色模式）
- [ ] 国际化（多语言 UI）
- [ ] 添加 Widget 小组件（一键启动识别）
- [ ] 无障碍优化（TalkBack 支持）

## 开发说明

当前版本为 **MVP**，语音识别使用 Mock 数据模拟输出。点击「开始」按钮后，会每隔 1.5-2 秒显示一条模拟的转写文本。

核心架构：
- `SpeechRecognitionService` 抽象接口定义了统一的识别 API
- `OfflineSpeechService` 和 `OnlineSpeechService` 分别实现
- `AudioCaptureService` 独立管理音频采集，与识别逻辑解耦
- UI 通过 Stream 监听转写结果，实时更新显示

后续接入真实 ASR 时，只需替换对应 Service 的内部实现，UI 层无需修改。

## License

MIT
