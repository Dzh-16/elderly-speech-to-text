import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

/// 音频采集服务
///
/// 使用 record 包进行真实麦克风音频采集。
/// 与具体识别逻辑解耦，识别服务可选择消费音频流。
class AudioCaptureService {
  final AudioRecorder _recorder = AudioRecorder();
  bool _isCapturing = false;

  // 振幅广播：内部订阅单次流，通过 BroadcastController 对外分发
  StreamSubscription<Amplitude>? _amplitudeSub;
  final StreamController<double> _amplitudeController =
      StreamController<double>.broadcast();

  /// 是否正在采集音频
  bool get isCapturing => _isCapturing;

  // ==================== 权限 ====================

  /// 检查麦克风权限（record 包内置，跨平台）
  Future<bool> hasPermission() async {
    try {
      return await _recorder.hasPermission();
    } catch (e) {
      debugPrint('AudioCapture: hasPermission 异常 — $e');
      return false;
    }
  }

  // ==================== 音量幅度流 ====================

  /// 麦克风音量幅度流（广播，可被多个监听者同时使用）
  ///
  /// 发出归一化的音量值（0.0 = 静音，1.0 = 最大音量）。
  Stream<double> get amplitudeStream => _amplitudeController.stream;

  // ==================== 采集控制 ====================

  /// 开始音频采集（麦克风打开，不保存文件）
  ///
  /// 使用 PCM 16-bit / 16kHz / 单声道配置，适合 ASR 引擎。
  /// path 为空字符串，不落盘保存，保护隐私。
  Future<void> startCapture() async {
    if (_isCapturing) {
      throw StateError('音频采集已在进行中');
    }

    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: '', // 不保存文件，保护隐私
      );

      // 确保振幅流只订阅一次（底层为单订阅流）
      _ensureAmplitudeListening();

      _isCapturing = true;
      debugPrint('AudioCapture: 麦克风已打开');
    } catch (e) {
      _isCapturing = false;
      debugPrint('AudioCapture: 打开麦克风失败 — $e');
      rethrow;
    }
  }

  /// 惰性订阅振幅流，只执行一次
  void _ensureAmplitudeListening() {
    if (_amplitudeSub != null) return;
    _amplitudeSub = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 150))
        .listen(
      (amp) {
        // amp.current 为 dB 值（约 -60 ~ 0），归一化到 0.0 ~ 1.0
        final db = amp.current;
        _amplitudeController.add(((db + 60) / 60).clamp(0.0, 1.0));
      },
      onError: (_) {},
    );
  }

  /// 开始采集并返回原始 PCM 音频流（预留 ASR 接入）
  ///
  /// 后续接入真实 ASR 时，可将此流直接送入识别引擎。
  Future<Stream<Uint8List>> startCaptureStream() async {
    if (_isCapturing) {
      throw StateError('音频采集已在进行中');
    }

    _ensureAmplitudeListening();

    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );
    _isCapturing = true;
    debugPrint('AudioCapture: 麦克风流已打开');
    return stream;
  }

  /// 停止音频采集
  Future<void> stopCapture() async {
    if (!_isCapturing) return;

    try {
      await _recorder.stop();
    } catch (e) {
      debugPrint('AudioCapture: 停止麦克风时出错 — $e');
    }
    _isCapturing = false;
    _amplitudeController.add(0.0);
    debugPrint('AudioCapture: 麦克风已关闭');
  }

  /// 释放资源
  Future<void> dispose() async {
    await stopCapture();
    _amplitudeSub?.cancel();
    _amplitudeSub = null;
    await _amplitudeController.close();
    try {
      _recorder.dispose();
    } catch (e) {
      debugPrint('AudioCapture: dispose 异常 — $e');
    }
  }
}
