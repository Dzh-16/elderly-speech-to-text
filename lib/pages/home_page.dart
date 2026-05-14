import 'dart:async';
import 'package:flutter/material.dart';
import '../models/transcript_segment.dart';
import '../models/recognition_mode.dart';
import '../services/speech_recognition_service.dart';
import '../services/offline_speech_service.dart';
import '../services/online_speech_service.dart';
import '../services/audio_capture_service.dart';
import '../widgets/mode_indicator.dart';
import '../widgets/large_text_display.dart';
import '../widgets/control_buttons.dart';
import '../utils/app_config.dart';
import 'settings_page.dart';

/// 主页面
///
/// 应用的唯一核心页面，包含模式指示器、大字幕显示区、控制按钮。
/// 设计原则：极简、老人友好、一屏完成所有操作。
class HomePage extends StatefulWidget {
  final AppConfig appConfig;

  const HomePage({super.key, required this.appConfig});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // ==================== 状态 ====================

  RecognitionMode _currentMode = RecognitionMode.offline;
  double _fontSize = 36;
  bool _isListening = false;
  bool _isInitialized = false;
  bool _isInitializing = false;
  String? _errorMessage;
  double _volume = 0.0; // 麦克风音量 0.0 ~ 1.0

  final List<TranscriptSegment> _segments = [];
  SpeechRecognitionService? _recognitionService;
  StreamSubscription<TranscriptSegment>? _transcriptSubscription;

  final AudioCaptureService _audioCapture = AudioCaptureService();
  StreamSubscription<double>? _amplitudeSubscription;

  // ==================== 生命周期 ====================

  @override
  void initState() {
    super.initState();
    _initService();
  }

  @override
  void dispose() {
    _amplitudeSubscription?.cancel();
    _transcriptSubscription?.cancel();
    _audioCapture.dispose();
    _recognitionService?.dispose();
    super.dispose();
  }

  // ==================== 服务管理 ====================

  Future<void> _initService() async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      // 先释放旧服务
      await _recognitionService?.dispose();

      _recognitionService = _buildService();

      await _recognitionService!.initialize();
      setState(() {
        _isInitialized = true;
        _isInitializing = false;
      });
    } catch (e) {
      setState(() {
        _isInitializing = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  SpeechRecognitionService _buildService() {
    switch (_currentMode) {
      case RecognitionMode.offline:
        return OfflineSpeechService(capture: _audioCapture);
      case RecognitionMode.online:
        return OnlineSpeechService(
          config: widget.appConfig,
          capture: _audioCapture,
        );
    }
  }

  /// 切换识别模式（从设置页返回后调用）
  Future<void> switchMode(RecognitionMode newMode) async {
    if (newMode == _currentMode && _isInitialized) return;

    if (_isListening) {
      await stopListening();
    }

    setState(() {
      _currentMode = newMode;
      _isInitialized = false;
    });

    await _initService();
  }

  // ==================== 识别控制 ====================

  Future<void> startListening() async {
    if (_isListening || !_isInitialized) return;

    setState(() => _errorMessage = null);

    // 第一步：在线模式隐私提示
    if (_currentMode == RecognitionMode.online) {
      final accepted = await _showOnlinePrivacyDialog();
      if (accepted != true) return;
    }

    // 第二步：检查麦克风权限
    try {
      final hasPermission = await _audioCapture.hasPermission();
      if (!hasPermission) {
        setState(() {
          _errorMessage = '请允许麦克风权限才能使用语音识别\n'
              '点击关闭按钮重试，或在系统设置中开启';
        });
        return;
      }
    } catch (e) {
      setState(() {
        _errorMessage = '无法检测麦克风权限，请检查系统设置';
      });
      return;
    }

    // 第二步：订阅音量变化（离线模式需要，在线 mock 也订阅无妨）
    _amplitudeSubscription?.cancel();
    _amplitudeSubscription = _audioCapture.amplitudeStream.listen(
      (vol) {
        if (mounted) setState(() => _volume = vol);
      },
      onError: (_) {},
    );

    // 第三步：启动识别服务（离线模式内部打开麦克风，在线模式 mock）
    try {
      final stream = _recognitionService!.startListening();
      _transcriptSubscription = stream.listen(
        (TranscriptSegment segment) {
          setState(() {
            // 结果替换规则：
            //   中间结果 → 替换上一个中间结果（实时更新）
            //   最终结果 → 替换上一个同内容中间结果；否则追加
            if (_segments.isNotEmpty && !_segments.last.isFinal) {
              // 上一个未完结，当前结果直接替换它
              _segments.last = segment;
            } else {
              _segments.add(segment);
            }
          });
        },
        onError: (error) {
          setState(() {
            _errorMessage = '识别出错：${error.toString().replaceFirst("Exception: ", "")}';
            _isListening = false;
          });
        },
      );

      setState(() => _isListening = true);
    } catch (e) {
      _amplitudeSubscription?.cancel();
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> stopListening() async {
    if (!_isListening) return;

    await _transcriptSubscription?.cancel();
    _transcriptSubscription = null;
    await _recognitionService?.stopListening();

    _amplitudeSubscription?.cancel();
    _amplitudeSubscription = null;

    setState(() {
      _isListening = false;
      _volume = 0.0;
    });
  }

  Future<bool?> _showOnlinePrivacyDialog() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('隐私提示', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        content: const Text(
          '在线识别模式会将您的语音上传到云端 API 进行处理。\n\n'
          '上传的音频仅用于语音识别，不会用于其他目的。\n\n'
          '如果您担心隐私，请切换到离线识别模式。',
          style: TextStyle(fontSize: 18, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消', style: TextStyle(fontSize: 18)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade600),
            child: const Text('同意并继续', style: TextStyle(fontSize: 18, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void clearAllText() {
    setState(() {
      _segments.clear();
      _errorMessage = null;
    });
  }

  // ==================== 字体控制 ====================

  void increaseFontSize() {
    setState(() {
      _fontSize = (_fontSize + 4).clamp(24, 72);
    });
  }

  void decreaseFontSize() {
    setState(() {
      _fontSize = (_fontSize - 4).clamp(24, 72);
    });
  }

  // ==================== 导航 ====================

  Future<void> _goToSettings() async {
    final result = await Navigator.push<RecognitionMode>(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsPage(
          appConfig: widget.appConfig,
          currentMode: _currentMode,
        ),
      ),
    );

    if (result != null && result != _currentMode) {
      await switchMode(result);
    }
  }

  // ==================== UI ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // 禁用 AppBar，最大化显示区域
      body: SafeArea(
        child: Column(
          children: [
            // 模式指示器
            ModeIndicator(
              mode: _currentMode,
              isListening: _isListening,
              volume: _volume,
            ),

            // 错误提示
            if (_errorMessage != null) _buildErrorBanner(),

            // 初始化中
            if (_isInitializing) _buildInitializingIndicator(),

            // 大字幕显示区域（占满剩余空间）
            Expanded(
              child: LargeTextDisplay(
                segments: _segments,
                fontSize: _fontSize,
                isEmpty: _segments.isEmpty,
              ),
            ),

            // 底部控制按钮
            ControlButtons(
              isListening: _isListening,
              isInitialized: _isInitialized,
              onStart: startListening,
              onPause: stopListening,
              onClear: clearAllText,
              onFontIncrease: increaseFontSize,
              onFontDecrease: decreaseFontSize,
              onSettings: _goToSettings,
            ),
          ],
        ),
      ),
    );
  }

  /// 错误提示横幅
  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      color: Colors.red.shade50,
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                fontSize: 16,
                color: Colors.red.shade800,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _errorMessage = null),
            child: Icon(Icons.close, color: Colors.red.shade400, size: 22),
          ),
        ],
      ),
    );
  }

  /// 初始化加载指示器
  Widget _buildInitializingIndicator() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.blue.shade50,
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(width: 12),
          Text(
            '正在初始化识别服务...',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
