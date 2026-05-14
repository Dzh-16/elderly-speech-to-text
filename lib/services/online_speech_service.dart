import 'dart:async';
import '../utils/app_config.dart';
import 'speech_recognition_service.dart';
import '../models/transcript_segment.dart';

/// 在线语音识别服务
///
/// 通过云端 API 进行语音识别，准确率更高。
/// 当前为占位实现（Mock 版本），后续接入真实云端 API。
///
/// 支持的 API 接入方案：
///   - 百度语音识别 REST API / WebSocket API
///   - 科大讯飞语音听写 WebSocket API
///   - 阿里云一句话识别 / 实时语音识别
///   - Azure Cognitive Services Speech-to-Text
///   - Google Cloud Speech-to-Text
///
/// 接入步骤：
///   1. 在对应平台注册并获取 API Key
///   2. 在 .env 中配置 API Key
///   3. 实现 _connectToApi 方法，根据 API 文档发送音频流
///   4. 解析返回的识别结果，转为 TranscriptSegment 流
class OnlineSpeechService extends SpeechRecognitionService {
  bool _initialized = false;
  bool _isListening = false;
  StreamController<TranscriptSegment>? _streamController;
  Timer? _mockTimer;
  final AppConfig _config;

  OnlineSpeechService({required AppConfig config}) : _config = config;

  @override
  bool get isListening => _isListening;

  @override
  bool get isInitialized => _initialized;

  @override
  Future<void> initialize() async {
    // TODO: 验证 API Key 是否有效
    final apiKey = _config.onlineApiKey;
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception(
        '在线 API Key 未配置。\n请在 .env 文件中设置 ONLINE_ASR_API_KEY',
      );
    }

    // TODO: 验证网络连接
    // TODO: 测试 API 连通性

    await Future.delayed(const Duration(milliseconds: 300));
    _initialized = true;
  }

  @override
  Stream<TranscriptSegment> startListening() {
    if (!_initialized) {
      throw StateError('在线识别服务尚未初始化，请先调用 initialize()');
    }

    if (_isListening) {
      throw StateError('已在识别中，请先停止当前识别');
    }

    _isListening = true;
    _streamController = StreamController<TranscriptSegment>.broadcast();

    // TODO: 替换为真实的 WebSocket / HTTP 流式识别
    // 示例（百度语音 WebSocket API）：
    //
    // _webSocket = await WebSocket.connect(_config.onlineApiUrl);
    // _webSocket!.listen((data) {
    //   final result = parseApiResponse(data);
    //   _streamController?.add(result);
    // });
    //
    // 示例（Azure Speech SDK）：
    //
    // final speechConfig = SpeechConfig.fromSubscription(
    //   _config.onlineApiKey!, 'eastasia',
    // );
    // _recognizer = SpeechRecognizer(speechConfig);
    // _recognizer!.recognized.listen((event) {
    //   _streamController?.add(TranscriptSegment(
    //     text: event.result.text,
    //     isFinal: true,
    //     timestamp: DateTime.now(),
    //   ));
    // });
    // await _recognizer!.startContinuousRecognitionAsync();

    // Mock：模拟在线识别
    _startMockOnlineTranscription();

    return _streamController!.stream;
  }

  @override
  Future<void> stopListening() async {
    if (!_isListening) return;

    _mockTimer?.cancel();
    _mockTimer = null;

    // TODO: 断开 WebSocket 连接或停止云端识别

    _isListening = false;
    await _streamController?.close();
    _streamController = null;
  }

  @override
  Future<void> dispose() async {
    await stopListening();
    _initialized = false;
  }

  /// Mock 在线转写
  /// TODO: 接入真实 API 后删除此方法
  void _startMockOnlineTranscription() {
    const mockSentences = [
      '你好，',
      '今天天气',
      '真不错。',
      '我们一起去',
      '公园散步吧。',
      '你想吃',
      '什么东西？',
      '中午我们',
      '可以一起去',
      '吃饭。',
      '好的，',
      '没问题。',
      '那就这么',
      '说定了。',
      '明天见！',
    ];

    int index = 0;

    _mockTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (timer) {
        if (!_isListening) {
          timer.cancel();
          return;
        }

        if (index < mockSentences.length) {
          _streamController?.add(
            TranscriptSegment(
              text: mockSentences[index],
              isFinal: true,
              timestamp: DateTime.now(),
              confidence: 0.98,
            ),
          );
          index++;
        } else {
          timer.cancel();
        }
      },
    );
  }
}
