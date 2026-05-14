# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述

面向听力障碍老人的实时语音转文字 Flutter App。sherpa-onnx 离线识别已完整集成，Windows 桌面已验证可运行，在线模式待接入真实 API。

## 运行命令

Flutter SDK 位于 `E:\Program\flutter`，需先设镜像和 PATH：

```powershell
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:Path = "E:\Program\flutter\bin;$env:Path"
```

```powershell
flutter pub get                          # 安装依赖
flutter run -d edge                      # Web 调试（sherpa-onnx 自动回退 mock）
```

**Windows 桌面运行**（两步，因为 `flutter run -d windows` 调试器连接会超时）：

```powershell
# 步骤 1：构建（每次改代码后需要）
flutter build windows --debug

# 步骤 2：启动（代码没改的话只需要这步）
Start-Process "build\windows\x64\runner\Debug\elderly_speech_to_text.exe"
```

> `pubspec.yaml` 中有 `dependency_overrides: record_linux: ^1.3.0` 修复 Windows 编译兼容性，不要删除。

## 核心架构

**服务接口**：`SpeechRecognitionService` 抽象类定义 `initialize()` / `startListening()` → `Stream<TranscriptSegment>` / `stopListening()` / `dispose()`。`OfflineSpeechService` 和 `OnlineSpeechService` 分别实现。

**AudioCaptureService 共享**：HomePage 创建一个 `AudioCaptureService` 实例，注入到 `OfflineSpeechService` 构造函数。HomePage 用它订阅 `amplitudeStream`（音量条），OfflineSpeechService 用它调用 `startCaptureStream()`（PCM 流送 sherpa-onnx）。两者共享同一个底层 `AudioRecorder`，不会冲突。

**状态管理**：纯 `setState`，无 Provider/Bloc。`_HomePageState` 持有所有状态（模式、字号、isListening、音量、segments 列表）。

**Segment 替换规则**（HomePage）：中间结果（isFinal=false）和最终结果（isFinal=true）都**替换**上一个未完结行。只有上一行已完结时新结果才**追加**。这样说话时文字实时更新不重复，说完后换行。

## sherpa-onnx 离线识别

条件导入结构（`dart:ffi` 在 Web 不可用）：

```
offline_speech_service.dart
  ├── sherpa_onnx_adapter_native.dart  (dart.library.ffi → 真实 sherpa_onnx)
  └── sherpa_onnx_adapter_stub.dart    (Web/mock fallback)
```

**模型加载**：`_prepareModelFiles()` 先尝试项目目录文件系统路径 `assets/models/<modelDir>/`，失败才走 Flutter asset bundle。桌面端直接文件系统加载（跳过 asset 打包）。

**音频管线**：
```
AudioCaptureService.startCaptureStream()  →  PCM Uint8List
  →  AudioConverter.pcm16ToFloat32()      →  Float32List
  →  adapter.acceptWaveform()              →  sherpa-onnx
  →  while (isReady) decode()             →  解码
  →  getResultText()                       →  文字
  →  isEndpoint() → reset()               →  句子边界
```

**去重策略**：每帧记录 `textBefore`，acceptWaveform + decode 后比较 `textAfter`，只在有解码且文本变化时才 emit。

**标点检测**：`_detectPunctuation()` 用最近 30 帧振幅趋势近似语调——结尾上扬→`？`，短促高峰→`！`，否则→`。`。最终结果文本 = `文字 + 标点 + \n`。

**模型文件**（不提交 Git，需用户手动下载）：4 个文件放入 `assets/models/sherpa-onnx-streaming-zipformer-bilingual-zh-en-2023-02-20/`：`encoder-epoch-99-avg-1.int8.onnx`（174MB）、`decoder-epoch-99-avg-1.onnx`（14MB）、`joiner-epoch-99-avg-1.onnx`（13MB）、`tokens.txt`（55KB）。`tokens.txt` 已提交 Git。

## 模式切换

HomePage → `Navigator.push(SettingsPage)` → 返回 `RecognitionMode` → `switchMode()` → `_buildService()` 重建服务 → `_initService()` 重新初始化。UI 层不感知具体实现。

## 关键文件

| 文件 | 职责 |
|------|------|
| `lib/pages/home_page.dart` | 核心页面：权限检查、音频/识别启停、segment 替换规则、错误展示 |
| `lib/services/offline_speech_service.dart` | sherpa-onnx 完整管线：模型加载、音频送识别、解码、标点、去重 |
| `lib/services/audio_capture_service.dart` | `record` 包封装：权限、startCaptureStream、振幅广播流 |
| `lib/services/sherpa_onnx_adapter_native.dart` | 条件导入 native 端：封装 OnlineRecognizer CRUD |
| `lib/utils/audio_converter.dart` | PCM 16-bit → Float32 转换 |

## 在线语音识别

`OnlineSpeechService` 使用百度语音 REST API，分段上传策略：持续录音 → 每 3 秒将累积 PCM 音频 base64 编码后 POST 到 API → 解析 JSON 结果 → 输出 `TranscriptSegment`（isFinal=true）。

**API Key 获取**：`AppConfig` 从 `--dart-define` 读取 `ONLINE_ASR_API_KEY` 和 `ONLINE_ASR_API_SECRET`。Token 通过百度 OAuth 接口获取（`https://aip.baidubce.com/oauth/2.0/token`），有效期 30 天，每天自动刷新。

**扩展其他 API**：修改 `_fetchAccessToken()` 和 `_recognizeChunk()` 两个方法即可，接口不变。

**在线模式启动流程**：点击开始 → 弹出隐私提示（同意/取消）→ 同意后检查麦克风权限 → 开始录音+上传。
