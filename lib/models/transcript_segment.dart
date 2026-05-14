/// 单条转写文本片段
class TranscriptSegment {
  /// 转写文本
  final String text;

  /// 是否为最终结果（false 表示中间结果，可能还会变）
  final bool isFinal;

  /// 时间戳
  final DateTime timestamp;

  /// 置信度 0.0 - 1.0
  final double confidence;

  const TranscriptSegment({
    required this.text,
    this.isFinal = false,
    required this.timestamp,
    this.confidence = 1.0,
  });

  @override
  String toString() => text;
}
