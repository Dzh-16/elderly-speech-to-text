/// Web 平台 stub — sherpa-onnx 不支持 Web（无 FFI）
///
/// 所有方法返回 null 或抛出 UnsupportedError

// ignore: unused_import
class SherpaOnnxRecognizerAdapter {
  bool get isAvailable => false;

  Future<void> initBindings() async {
    throw UnsupportedError('sherpa-onnx 不支持 Web 平台');
  }

  Future<void> createRecognizer({
    required String encoder,
    required String decoder,
    required String joiner,
    required String tokens,
  }) async {
    throw UnsupportedError('sherpa-onnx 不支持 Web 平台');
  }

  dynamic createStream() {
    throw UnsupportedError('sherpa-onnx 不支持 Web 平台');
  }

  void acceptWaveform(dynamic stream, dynamic samples, int sampleRate) {}

  bool isReady(dynamic stream) => false;

  void decode(dynamic stream) {}

  String getResultText(dynamic stream) => '';

  bool isEndpoint(dynamic stream) => false;

  void reset(dynamic stream) {}

  void freeStream(dynamic stream) {}

  void freeRecognizer() {}
}
