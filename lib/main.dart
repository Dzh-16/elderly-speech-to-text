import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'utils/app_config.dart';

/// 应用入口
///
/// 使用方式：
///   在线 API Key 通过 --dart-define 传入：
///   flutter run --dart-define=ONLINE_ASR_API_KEY=your_key_here
///
///   也可在 .env 文件中配置（需搭配 flutter_dotenv 包使用）。
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 锁定竖屏，避免老人误触横屏导致界面混乱
  // 注释掉此行可解除限制，允许横竖屏自适应
  // await SystemChrome.setPreferredOrientations([
  //   DeviceOrientation.portraitUp,
  // ]);

  // 初始化应用配置
  final appConfig = AppConfig();
  await appConfig.initialize();

  runApp(ElderlySpeechApp(appConfig: appConfig));
}
