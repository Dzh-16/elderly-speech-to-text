import '../models/transcript_segment.dart';

/// 语音识别服务抽象接口
/// 所有识别模式（离线/在线）都必须实现此接口
abstract class SpeechRecognitionService {
  /// 初始化识别服务（加载模型或验证 API Key）
  Future<void> initialize();

  /// 开始持续识别，返回转写结果流
  Stream<TranscriptSegment> startListening();

  /// 停止识别
  Future<void> stopListening();

  /// 释放资源
  Future<void> dispose();

  /// 当前是否正在识别
  bool get isListening;

  /// 服务是否已初始化
  bool get isInitialized;
}
