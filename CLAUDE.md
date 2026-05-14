# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述

面向听力障碍/听力下降老人的实时语音转文字 Flutter App。MVP 阶段语音识别为 Mock 实现，离线/在线模式可切换。

## 运行命令

此环境 Flutter SDK 位于 `E:\Program\flutter`，需先设镜像：

```powershell
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:Path = "E:\Program\flutter\bin;$env:Path"
```

安装依赖：`flutter pub get`

运行（无 Android SDK，用 Edge 或 Windows 桌面）：

```powershell
flutter run -d edge       # 浏览器（已验证可用）
flutter run -d windows    # Windows 桌面（需先解决工具下载缓存冲突）
```

传入在线 API Key：`flutter run -d edge --dart-define=ONLINE_ASR_API_KEY=xxx`

## 核心架构

**服务模式切换**：`SpeechRecognitionService` 是抽象接口（`initialize()` / `startListening()` → `Stream<TranscriptSegment>` / `stopListening()` / `dispose()`）。`OfflineSpeechService` 和 `OnlineSpeechService` 分别实现该接口。HomePage 在切换模式时调用 `_buildService()` → `_initService()` 重建服务实例并重新初始化。UI 层不感知具体实现。

**状态管理**：HomePage 使用纯 `setState`（无 Provider/Bloc）。所有状态（模式、字号、识别中、错误信息）集中在 `_HomePageState`。AppConfig 通过构造函数注入，为 `ChangeNotifier` 但当前仅在 SettingsPage 调用其 setter。

**实时转写流**：`SpeechRecognitionService.startListening()` 返回 `Stream<TranscriptSegment>`。HomePage 用 `_transcriptSubscription` 订阅该流，每次收到新 segment 追加到 `_segments` 列表并 `setState` 触发重建。`LargeTextDisplay` 用 `SingleChildScrollView(reverse: true)` 自动滚动到底部。

**模式切换数据流**：`HomePage` → `Navigator.push(SettingsPage)` → SettingsPage 返回 `RecognitionMode` → HomePage 调用 `switchMode()` 停止当前识别 → 释放旧服务 → 构建新服务 → 重新初始化。

## sherpa-onnx 离线识别架构

`sherpa_onnx` 依赖 `dart:ffi` 无法在 Web 编译。使用条件导入隔离：

```
offline_speech_service.dart          ← 条件导入适配器
  ├── sherpa_onnx_adapter_native.dart  (dart.library.ffi → 真实 sherpa_onnx)
  └── sherpa_onnx_adapter_stub.dart    (fallback → 方法返回空)
```

`SherpaOnnxRecognizerAdapter` 封装了所有 sherpa-onnx 调用：
`initBindings()` → `createRecognizer()` → `createStream()` → `acceptWaveform()` →
`isReady()` → `decode()` → `getResultText()` → `isEndpoint()` → `reset()` → `freeStream()` → `freeRecognizer()`

音频流路径：`AudioCaptureService.startCaptureStream()` → PCM Uint8List → `AudioConverter.pcm16ToFloat32()` → Float32List → `adapter.acceptWaveform()` → 解码 → `getResultText()` → `TranscriptSegment` 流

### 接入真实 ASR 的修改点

- **离线已完成**：sherpa-onnx 已集成，下载模型放入 `assets/models/` 即可
- **在线待接入** `lib/services/online_speech_service.dart`：替换 `_startMockOnlineTranscription()` 为 WebSocket/HTTP API，API Key 从 `AppConfig.onlineApiKey` 读取

## 平台与设备

- 主目标 Android，但当前环境无 Android SDK
- Web (Edge/Chrome) 用于 UI 调试，sherpa-onnx 自动回退 mock
- Native (Windows/Android) 支持真实 sherpa-onnx
- Windows 构建工具下载偶有文件锁冲突

## 环境配置

- `.env.example` 是模板，实际 `.env` 已在 `.gitignore` 排除
- API Key 通过 `--dart-define=ONLINE_ASR_API_KEY=xxx` 传入，由 `AppConfig` 中 `String.fromEnvironment` 读取
- `permission_handler` 和 `record` 在 Web 平台功能有限，Mock 模式不受影响
