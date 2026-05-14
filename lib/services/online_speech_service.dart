import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'speech_recognition_service.dart';
import 'audio_capture_service.dart';
import '../models/transcript_segment.dart';
import '../utils/app_config.dart';

/// 在线语音识别服务
///
/// 调用云端 ASR API（默认百度语音识别）进行语音转文字。
/// 采用分段上传策略：持续录音，每 3 秒将累积的 PCM 音频发送到 API。
class OnlineSpeechService extends SpeechRecognitionService {
  final AppConfig _config;
  final AudioCaptureService _capture;

  bool _isListening = false;
  bool _isInitialized = false;
  String? _accessToken;

  StreamController<TranscriptSegment>? _resultController;
  StreamSubscription<Uint8List>? _audioSub;
  Timer? _uploadTimer;
  final List<int> _audioBuffer = [];
  Timer? _tokenRefreshTimer;

  @override
  bool get isListening => _isListening;

  @override
  bool get isInitialized => _isInitialized;

  OnlineSpeechService({
    required AppConfig config,
    required AudioCaptureService capture,
  })  : _config = config,
        _capture = capture;

  // ==================== 初始化 ====================

  @override
  Future<void> initialize() async {
    final key = _config.onlineApiKey;
    if (key == null || key.isEmpty) {
      _isInitialized = true;
      // 延迟到 startListening 时才报错，让 HomePage 统一处理
      return;
    }

    try {
      await _fetchAccessToken();
      _startTokenAutoRefresh();
      _isInitialized = true;
      debugPrint('OnlineASR: 初始化成功');
    } catch (e) {
      debugPrint('OnlineASR: 初始化失败 — $e');
      _isInitialized = true; // 仍标记为已初始化，错误在 startListening 时展示
    }
  }

  // ==================== Token 管理（百度 API） ====================

  Future<void> _fetchAccessToken() async {
    final key = _config.onlineApiKey!;
    final secret = _config.onlineApiSecret ?? '';

    // 百度 Token 地址固定，与 ASR 地址分离
    const tokenUrl = 'https://aip.baidubce.com/oauth/2.0/token';
    final url = '$tokenUrl'
        '?grant_type=client_credentials'
        '&client_id=$key'
        '&client_secret=$secret';

    final response = await http.get(Uri.parse(url)).timeout(
      const Duration(seconds: 10),
    );

    if (response.statusCode != 200) {
      throw Exception('获取 API Token 失败（HTTP ${response.statusCode}）');
    }

    final json = jsonDecode(response.body);
    if (json['error'] != null) {
      throw Exception('获取 API Token 失败：${json['error_description'] ?? json['error']}');
    }

    _accessToken = json['access_token'];
    debugPrint('OnlineASR: Token 获取成功');
  }

  void _startTokenAutoRefresh() {
    _tokenRefreshTimer?.cancel();
    _tokenRefreshTimer = Timer.periodic(
      // 百度 Token 有效期 30 天，每天刷新一次
      const Duration(hours: 24),
      (_) async {
        try {
          await _fetchAccessToken();
        } catch (e) {
          debugPrint('OnlineASR: Token 自动刷新失败 — $e');
        }
      },
    );
  }

  // ==================== 识别控制 ====================

  @override
  Stream<TranscriptSegment> startListening() {
    _validateReady();

    _resultController = StreamController<TranscriptSegment>.broadcast();
    _isListening = true;
    _audioBuffer.clear();

    _capture.startCaptureStream().then((pcmStream) {
      _audioSub = pcmStream.listen(
        _onAudioData,
        onError: (e) => _emitError('音频采集错误：$e'),
      );
    }).catchError((e) {
      _emitError('打开麦克风失败：$e');
    });

    // 每 3 秒上传一次累积音频
    _uploadTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _uploadAndRecognize();
    });

    return _resultController!.stream;
  }

  void _validateReady() {
    if (!_isInitialized) {
      throw StateError('在线识别服务尚未初始化');
    }
    if (_isListening) {
      throw StateError('已在识别中');
    }
    final key = _config.onlineApiKey;
    if (key == null || key.isEmpty) {
      throw Exception(
        '在线 API Key 未配置\n\n请在 .env 或编译参数中设置 ONLINE_ASR_API_KEY\n详见 README.md',
      );
    }
    if (_accessToken == null) {
      throw Exception('在线 API 认证失败\n请检查 API Key 和 Secret 是否正确');
    }
  }

  void _onAudioData(Uint8List bytes) {
    if (!_isListening) return;
    _audioBuffer.addAll(bytes);
  }

  // ==================== 上传和识别 ====================

  Future<void> _uploadAndRecognize() async {
    if (!_isListening || _audioBuffer.isEmpty) return;

    // 取出当前累积的音频数据
    final chunk = Uint8List.fromList(_audioBuffer);
    _audioBuffer.clear();

    try {
      final text = await _recognizeChunk(chunk);

      if (text.isNotEmpty && !_resultController!.isClosed) {
        _resultController!.add(TranscriptSegment(
          text: text,
          isFinal: true,
          timestamp: DateTime.now(),
        ));
      }
    } catch (e) {
      debugPrint('OnlineASR: 识别失败 — $e');
      if (!_resultController!.isClosed) {
        _resultController!.add(TranscriptSegment(
          text: '[识别失败：${_friendlyNetworkError(e.toString())}]',
          isFinal: true,
          timestamp: DateTime.now(),
        ));
      }
    }
  }

  Future<String> _recognizeChunk(Uint8List pcmData) async {
    final token = _accessToken!;

    // 构建请求体（百度 REST API 格式）
    final body = {
      'format': 'pcm',
      'rate': 16000,
      'channel': 1,
      'cuid': 'elderly_stt_app',
      'token': token,
      'speech': base64Encode(pcmData),
      'len': pcmData.length,
    };

    final baseUrl = _config.onlineApiUrl ?? 'https://vop.baidu.com';
    final url = '$baseUrl/server_api';

    final response = await http
        .post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('API 请求失败（HTTP ${response.statusCode}）');
    }

    final json = jsonDecode(response.body);

    final errNo = json['err_no'];
    final errMsg = json['err_msg'];

    if (errNo != 0) {
      throw Exception('识别错误：$errMsg（错误码 $errNo）');
    }

    final results = json['result'] as List?;
    if (results == null || results.isEmpty) return '';

    return results.first.toString().trim();
  }

  void _emitError(String message) {
    if (!_resultController!.isClosed) {
      _resultController!.addError(Exception(message));
    }
  }

  String _friendlyNetworkError(String raw) {
    if (raw.contains('timeout') || raw.contains('Timeout')) {
      return '网络超时，请检查网络连接';
    }
    if (raw.contains('SocketException') || raw.contains('Connection refused')) {
      return '网络不可用，请检查网络连接';
    }
    if (raw.contains('401') || raw.contains('403')) {
      return 'API 认证失败，请检查 Key';
    }
    if (raw.contains('err_no') || raw.contains('错误码')) {
      return raw.replaceFirst('Exception: ', '').replaceFirst('识别错误：', '');
    }
    return '网络错误，请重试';
  }

  // ==================== 停止和释放 ====================

  @override
  Future<void> stopListening() async {
    if (!_isListening) return;

    _isListening = false;
    _uploadTimer?.cancel();
    _uploadTimer = null;
    await _audioSub?.cancel();
    _audioSub = null;
    await _capture.stopCapture();

    // 最后一次上传剩余音频
    if (_audioBuffer.isNotEmpty) {
      final chunk = Uint8List.fromList(_audioBuffer);
      _audioBuffer.clear();
      try {
        final text = await _recognizeChunk(chunk);
        if (text.isNotEmpty && !_resultController!.isClosed) {
          _resultController!.add(TranscriptSegment(
            text: text,
            isFinal: true,
            timestamp: DateTime.now(),
          ));
        }
      } catch (_) {}
    }

    await _resultController?.close();
    _resultController = null;
  }

  @override
  Future<void> dispose() async {
    await stopListening();
    _tokenRefreshTimer?.cancel();
    _tokenRefreshTimer = null;
    _isInitialized = false;
  }
}
