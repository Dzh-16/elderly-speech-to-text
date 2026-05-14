import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'speech_recognition_service.dart';
import 'audio_capture_service.dart';
import 'sherpa_onnx_adapter_stub.dart'
    if (dart.library.ffi) 'sherpa_onnx_adapter_native.dart';
import '../models/transcript_segment.dart';
import '../utils/audio_converter.dart';

/// 离线语音识别服务 — 基于 sherpa-onnx
///
/// 使用 sherpa-onnx Streaming ASR 引擎进行离线语音识别。
/// AudioCaptureService 由外部注入，与 HomePage 共享同一实例。
///
/// 平台支持：
///   - Native (Android/iOS/Windows/macOS/Linux): 真实 sherpa-onnx 识别
///   - Web: 自动回退到 mock 转录（sherpa-onnx 不支持 Web）
class OfflineSpeechService extends SpeechRecognitionService {
  // ==================== 模型文件常量 ====================

  static const String _modelAssetPrefix = 'assets/models';
  static const String _modelDirName =
      'sherpa-onnx-streaming-zipformer-bilingual-zh-en-2023-02-20';
  static const String _encoderFile = 'encoder-epoch-99-avg-1.int8.onnx';
  static const String _decoderFile = 'decoder-epoch-99-avg-1.onnx';
  static const String _joinerFile = 'joiner-epoch-99-avg-1.onnx';
  static const String _tokensFile = 'tokens.txt';
  static const int _sampleRate = 16000;

  // ==================== 核心对象 ====================

  final AudioCaptureService _capture;
  final SherpaOnnxRecognizerAdapter _adapter = SherpaOnnxRecognizerAdapter();
  dynamic _stream; // sherpa_onnx.OnlineStream

  // ==================== 状态 ====================

  bool _isListening = false;
  bool _isInitialized = false;
  bool _usingSherpaOnnx = false;
  String? _modelError;

  StreamController<TranscriptSegment>? _resultController;
  StreamSubscription<Uint8List>? _audioSub;

  // 语调近似：追踪最近振幅用于判断标点
  final List<double> _recentAmplitudes = [];
  static const int _amplitudeWindow = 30; // 保留最近 30 帧 (~1.5 秒)

  @override
  bool get isListening => _isListening;

  @override
  bool get isInitialized => _isInitialized;

  bool get isMockFallback => _isInitialized && !_usingSherpaOnnx;

  String? get modelError => _modelError;

  // ==================== 构造函数 ====================

  OfflineSpeechService({required AudioCaptureService capture})
      : _capture = capture;

  // ==================== 初始化 ====================

  @override
  Future<void> initialize() async {
    if (!_adapter.isAvailable) {
      debugPrint('OfflineASR: sherpa-onnx 不可用（当前平台不支持 FFI）→ 回退到 mock');
      _isInitialized = true;
      _usingSherpaOnnx = false;
      return;
    }

    try {
      final modelDir = await _prepareModelFiles();
      await _adapter.initBindings();
      await _adapter.createRecognizer(
        encoder: p.join(modelDir, _encoderFile),
        decoder: p.join(modelDir, _decoderFile),
        joiner: p.join(modelDir, _joinerFile),
        tokens: p.join(modelDir, _tokensFile),
      );

      _usingSherpaOnnx = true;
      debugPrint('OfflineASR: sherpa-onnx 初始化成功');
    } catch (e) {
      debugPrint('OfflineASR: sherpa-onnx 初始化失败 — $e');
      _modelError = _friendlyError(e.toString());
      _usingSherpaOnnx = false;
    }

    _isInitialized = true;
  }

  // ==================== 模型文件准备 ====================

  Future<String> _prepareModelFiles() async {
    final files = [_encoderFile, _decoderFile, _joinerFile, _tokensFile];

    // 方案一：桌面端直接使用文件系统路径（跳过 asset bundle，避免大文件打包问题）
    final projectDir = Directory.current.path;
    final localModelDir = p.join(projectDir, _modelAssetPrefix, _modelDirName);

    if (await _validateModelFiles(localModelDir, files)) {
      debugPrint('OfflineASR: 从项目目录加载模型 → $localModelDir');
      return localModelDir;
    }

    // 方案二：复制到应用文档目录（移动端 asset bundle 方式）
    final appDir = await getApplicationDocumentsDirectory();
    final modelDir = p.join(appDir.path, _modelDirName);

    final dir = Directory(modelDir);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    for (final file in files) {
      final destPath = p.join(modelDir, file);
      final dest = File(destPath);
      if (!await dest.exists()) {
        final assetPath = '$_modelAssetPrefix/$_modelDirName/$file';
        try {
          final bytes = await rootBundle.load(assetPath);
          await dest.writeAsBytes(bytes.buffer.asUint8List());
        } catch (e) {
          throw Exception(
            '模型文件缺失：$assetPath\n'
            '请从 GitHub Releases 下载模型，放入 assets/models/$_modelDirName/ 目录',
          );
        }
      }
    }

    return modelDir;
  }

  Future<bool> _validateModelFiles(String dirPath, List<String> files) async {
    for (final file in files) {
      final f = File(p.join(dirPath, file));
      if (!await f.exists()) return false;
      // encoder 文件应 > 50MB，过滤残缺下载
      if (file == _encoderFile && await f.length() < 50 * 1024 * 1024) return false;
    }
    return true;
  }

  String _friendlyError(String raw) {
    if (raw.contains('assets/models') || raw.contains('rootBundle')) {
      return '离线模型未安装\n\n'
          '请下载 sherpa-onnx 模型文件，放入：\n'
          'assets/models/$_modelDirName/\n\n'
          '详见 README 的「离线 ASR 模型接入」章节';
    }
    return '离线识别服务启动失败\n$raw';
  }

  // ==================== 识别控制 ====================

  @override
  Stream<TranscriptSegment> startListening() {
    if (!_isInitialized) {
      throw StateError('离线识别服务尚未初始化');
    }
    if (_isListening) {
      throw StateError('已在识别中');
    }

    _resultController = StreamController<TranscriptSegment>.broadcast();
    _isListening = true;

    if (_usingSherpaOnnx) {
      _startSherpaOnnxRecognition();
    } else {
      _startMockRecognition();
    }

    return _resultController!.stream;
  }

  void _startSherpaOnnxRecognition() {
    _stream = _adapter.createStream();

    _capture.startCaptureStream().then((pcmStream) {
      _audioSub = pcmStream.listen(
        _processAudioChunk,
        onError: (e) => _emitError('音频采集错误：$e'),
      );
    }).catchError((e) {
      _emitError('打开麦克风失败：$e');
    });
  }

  void _processAudioChunk(Uint8List bytes) {
    if (_stream == null || !_isListening) return;

    try {
      final samples = AudioConverter.pcm16ToFloat32(bytes);

      // 记录当前帧的平均振幅（用于语调近似）
      double sum = 0;
      for (final s in samples) { sum += s.abs(); }
      final avgAmp = sum / samples.length;
      _recentAmplitudes.add(avgAmp);
      if (_recentAmplitudes.length > _amplitudeWindow) {
        _recentAmplitudes.removeAt(0);
      }

      // 记录解码前的文本
      final textBefore = _adapter.getResultText(_stream).trim();

      _adapter.acceptWaveform(_stream, samples, _sampleRate);

      var decoded = false;
      while (_adapter.isReady(_stream)) {
        _adapter.decode(_stream);
        decoded = true;
      }

      // 只在新解码产生后才检查结果变化
      if (decoded) {
        final rawText = _adapter.getResultText(_stream).trim();

        if (rawText.isNotEmpty && rawText != textBefore) {
          debugPrint('OfflineASR: 识别结果 → "$rawText"');
          _emitSegment(TranscriptSegment(
            text: rawText,
            isFinal: false,
            timestamp: DateTime.now(),
          ));
        }
      }

      if (_adapter.isEndpoint(_stream)) {
        final finalText = _adapter.getResultText(_stream).trim();
        if (finalText.isNotEmpty) {
          final punct = _detectPunctuation(finalText);
          debugPrint('OfflineASR: 端点 → "$finalText$punct"');
          _emitSegment(TranscriptSegment(
            text: '$finalText$punct\n',
            isFinal: true,
            timestamp: DateTime.now(),
          ));
        }
        _adapter.reset(_stream);
        _recentAmplitudes.clear();
      }
    } catch (e) {
      debugPrint('OfflineASR: 音频处理错误 — $e');
    }
  }

  /// 根据文字内容 + 振幅趋势判断标点符号
  String _detectPunctuation(String text) {
    // 优先：文字内容匹配
    if (_isQuestionText(text)) return '？';
    if (_isExclamationText(text)) return '！';

    if (_recentAmplitudes.length < 6) return '。';

    final amps = _recentAmplitudes;
    final avg = amps.reduce((a, b) => a + b) / amps.length;
    final peak = amps.reduce((a, b) => a > b ? a : b);
    final third = amps.length ~/ 3;
    final earlyAvg = amps.take(2 * third).reduce((a, b) => a + b) / (2 * third);
    final lateAvg = amps.skip(2 * third).reduce((a, b) => a + b) / third;

    // 振幅上扬 → 问号
    if (lateAvg > earlyAvg * 1.3 && lateAvg > avg) return '？';

    // 短句 + 峰值突出 → 感叹号
    if (amps.length < 20 && peak > avg * 3.0 && peak > 0.005) return '！';

    return '。';
  }

  /// 文本是否包含疑问特征
  bool _isQuestionText(String text) {
    const questionWords = [
      '吗', '呢', '吧',           // 疑问语气词
      '什么', '怎么', '怎么样',    // 疑问代词
      '谁', '哪', '哪个', '哪里',  // 疑问代词
      '几', '多少',               // 数量疑问
      '是不是', '有没有', '能不能', '可不可以',
      '为什么', '干嘛', '咋',
      '？', '?',                  // 已有问号
    ];
    return questionWords.any((w) => text.contains(w));
  }

  /// 文本是否包含感叹特征
  bool _isExclamationText(String text) {
    const exclamationWords = [
      '太', '真', '好', '多',    // 程度词（感叹句常见）
      '啊', '呀', '哇', '哎',    // 感叹语气词
      '！', '!',                 // 已有感叹号
    ];
    // 需要长度较短（感叹通常简短）
    if (text.length > 10) return false;
    return exclamationWords.any((w) => text.contains(w));
  }

  void _startMockRecognition() {
    const sentences = [
      '离线模型尚未安装。',
      '请按照 README 说明',
      '下载并安装 sherpa-onnx 模型文件。',
      '或切换到在线模式。',
    ];

    int i = 0;
    Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!_isListening || i >= sentences.length) {
        timer.cancel();
        return;
      }
      _emitSegment(TranscriptSegment(
        text: sentences[i],
        isFinal: true,
        timestamp: DateTime.now(),
      ));
      i++;
    });
  }

  void _emitSegment(TranscriptSegment segment) {
    if (!_resultController!.isClosed) {
      _resultController!.add(segment);
    }
  }

  void _emitError(String message) {
    if (!_resultController!.isClosed) {
      _resultController!.addError(Exception(message));
    }
  }

  @override
  Future<void> stopListening() async {
    if (!_isListening) return;

    _isListening = false;
    await _audioSub?.cancel();
    _audioSub = null;
    await _capture.stopCapture();

    if (_stream != null) {
      _adapter.freeStream(_stream);
      _stream = null;
    }

    await _resultController?.close();
    _resultController = null;
  }

  @override
  Future<void> dispose() async {
    await stopListening();
    _adapter.freeRecognizer();
    _isInitialized = false;
    _usingSherpaOnnx = false;
  }
}
