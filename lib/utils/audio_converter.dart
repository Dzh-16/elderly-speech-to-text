import 'dart:typed_data';

/// PCM 音频格式转换工具
///
/// sherpa-onnx 的 acceptWaveform 需要 Float32List 格式的采样数据，
/// 而 record 包输出的是 16-bit PCM 字节流，需要做转换。
class AudioConverter {
  /// 将 16-bit PCM 字节流转换为 Float32 采样数组
  ///
  /// [bytes] 为原始 PCM 字节（16-bit signed int, little-endian）
  /// 返回归一化到 [-1.0, 1.0] 的 Float32 数组
  static Float32List pcm16ToFloat32(Uint8List bytes) {
    final int numSamples = bytes.length ~/ 2;
    final Float32List samples = Float32List(numSamples);
    final ByteData byteData = ByteData.view(bytes.buffer, bytes.offsetInBytes, bytes.length);

    for (int i = 0; i < numSamples; i++) {
      final int16 = byteData.getInt16(i * 2, Endian.little);
      samples[i] = (int16 / 32768.0).clamp(-1.0, 1.0);
    }

    return samples;
  }
}
