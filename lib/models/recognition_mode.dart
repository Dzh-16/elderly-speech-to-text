/// 语音识别模式枚举
enum RecognitionMode {
  /// 离线识别：使用本地模型，不上传音频，保护隐私
  offline,

  /// 在线识别：调用云端 API，准确率更高
  online,
}

/// 模式的中文显示名称
extension RecognitionModeLabel on RecognitionMode {
  String get label {
    switch (this) {
      case RecognitionMode.offline:
        return '离线识别';
      case RecognitionMode.online:
        return '在线识别';
    }
  }

  String get description {
    switch (this) {
      case RecognitionMode.offline:
        return '语音不会上传，完全本地处理';
      case RecognitionMode.online:
        return '语音发送到云端 API 进行识别';
    }
  }
}

/// 识别语言
enum RecognitionLanguage {
  zhCN,
  enUS,
}

extension RecognitionLanguageLabel on RecognitionLanguage {
  String get label {
    switch (this) {
      case RecognitionLanguage.zhCN:
        return '中文普通话';
      case RecognitionLanguage.enUS:
        return 'English';
    }
  }

  String get code {
    switch (this) {
      case RecognitionLanguage.zhCN:
        return 'zh-CN';
      case RecognitionLanguage.enUS:
        return 'en-US';
    }
  }
}
