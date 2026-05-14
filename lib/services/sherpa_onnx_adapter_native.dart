import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

/// Native 平台 sherpa-onnx 适配器（Android / iOS / Windows / macOS / Linux）
class SherpaOnnxRecognizerAdapter {
  sherpa_onnx.OnlineRecognizer? _recognizer;
  bool _bindingsReady = false;

  bool get isAvailable => true;

  Future<void> initBindings() async {
    if (_bindingsReady) return;
    sherpa_onnx.initBindings();
    _bindingsReady = true;
    debugPrint('sherpa-onnx: FFI bindings initialized');
  }

  Future<void> createRecognizer({
    required String encoder,
    required String decoder,
    required String joiner,
    required String tokens,
  }) async {
    if (!_bindingsReady) {
      await initBindings();
    }

    final modelConfig = sherpa_onnx.OnlineModelConfig(
      transducer: sherpa_onnx.OnlineTransducerModelConfig(
        encoder: encoder,
        decoder: decoder,
        joiner: joiner,
      ),
      tokens: tokens,
      modelType: 'zipformer',
    );

    final config = sherpa_onnx.OnlineRecognizerConfig(model: modelConfig);
    _recognizer = sherpa_onnx.OnlineRecognizer(config);
    debugPrint('sherpa-onnx: Recognizer created');
  }

  /// 创建识别流
  dynamic createStream() {
    if (_recognizer == null) throw StateError('Recognizer not initialized');
    return _recognizer!.createStream();
  }

  /// 送入音频采样
  void acceptWaveform(dynamic stream, Float32List samples, int sampleRate) {
    (stream as sherpa_onnx.OnlineStream)
        .acceptWaveform(samples: samples, sampleRate: sampleRate);
  }

  /// 是否有可用解码结果
  bool isReady(dynamic stream) {
    return _recognizer!.isReady(stream as sherpa_onnx.OnlineStream);
  }

  /// 执行解码
  void decode(dynamic stream) {
    _recognizer!.decode(stream as sherpa_onnx.OnlineStream);
  }

  /// 获取当前识别结果文本
  String getResultText(dynamic stream) {
    return _recognizer!.getResult(stream as sherpa_onnx.OnlineStream).text;
  }

  /// 检测句子结束
  bool isEndpoint(dynamic stream) {
    return _recognizer!.isEndpoint(stream as sherpa_onnx.OnlineStream);
  }

  /// 重置流状态
  void reset(dynamic stream) {
    _recognizer!.reset(stream as sherpa_onnx.OnlineStream);
  }

  /// 释放流资源
  void freeStream(dynamic stream) {
    (stream as sherpa_onnx.OnlineStream).free();
  }

  /// 释放识别器
  void freeRecognizer() {
    _recognizer?.free();
    _recognizer = null;
    _bindingsReady = false;
  }
}
