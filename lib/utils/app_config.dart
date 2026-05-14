import 'package:flutter/foundation.dart';

/// 应用配置管理
///
/// 管理应用的全局配置，包括 API Key、语言偏好等。
/// API Key 不应硬编码，从环境变量或安全存储中读取。
class AppConfig extends ChangeNotifier {
  // ==================== 在线 API 配置 ====================

  String? _onlineApiKey;
  String? _onlineApiSecret;
  String? _onlineApiUrl;
  String? _onlineApiProvider;

  /// 在线语音识别 API Key（百度为 client_id）
  String? get onlineApiKey => _onlineApiKey;

  /// 在线语音识别 API Secret（百度为 client_secret）
  String? get onlineApiSecret => _onlineApiSecret;

  /// 在线语音识别 API 地址
  String? get onlineApiUrl => _onlineApiUrl;

  /// 在线识别服务商：baidu / azure / custom
  String? get onlineApiProvider => _onlineApiProvider;

  // ==================== 应用设置 ====================

  String _language = 'zh-CN';
  bool _saveTranscript = false;

  /// 识别语言代码
  String get language => _language;

  /// 是否保存转写记录
  bool get saveTranscript => _saveTranscript;

  // ==================== 初始化 ====================

  /// 初始化配置
  /// 从环境变量或安全存储中读取敏感信息
  Future<void> initialize() async {
    // TODO: 从安全存储读取配置
    // 生产环境中应从 flutter_secure_storage 读取：
    //
    // const storage = FlutterSecureStorage();
    // _onlineApiKey = await storage.read(key: 'api_key');

    // 开发阶段从编译时常量读取（在 main.dart 中通过 --dart-define 传入）
    _onlineApiKey = const String.fromEnvironment(
      'ONLINE_ASR_API_KEY',
      defaultValue: '',
    );
    _onlineApiSecret = const String.fromEnvironment(
      'ONLINE_ASR_API_SECRET',
      defaultValue: '',
    );
    _onlineApiUrl = const String.fromEnvironment(
      'ONLINE_ASR_API_URL',
      defaultValue: '',
    );
    _onlineApiProvider = const String.fromEnvironment(
      'ONLINE_ASR_PROVIDER',
      defaultValue: 'baidu',
    );

    // 如果编译时常量为空，尝试从环境变量读取
    if (_onlineApiKey == null || _onlineApiKey!.isEmpty) {
      _onlineApiKey = _envOrDefault('ONLINE_ASR_API_KEY', '');
    }

    notifyListeners();
  }

  /// 从系统环境变量读取，带默认值
  String? _envOrDefault(String key, String defaultValue) {
    // 在 Flutter 中无法直接读取系统环境变量
    // 推荐使用 --dart-define 或 flutter_secure_storage
    return defaultValue;
  }

  /// 设置在线 API Key
  Future<void> setOnlineApiKey(String key) async {
    _onlineApiKey = key;
    // TODO: 保存到安全存储
    notifyListeners();
  }

  /// 设置识别语言
  Future<void> setLanguage(String languageCode) async {
    _language = languageCode;
    notifyListeners();
  }

  /// 设置是否保存转写记录
  Future<void> setSaveTranscript(bool save) async {
    _saveTranscript = save;
    notifyListeners();
  }
}
