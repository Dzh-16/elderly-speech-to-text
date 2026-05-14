import 'package:flutter/material.dart';
import 'utils/app_config.dart';
import 'pages/home_page.dart';

/// 应用根组件
///
/// 配置全局主题，确保老人友好的视觉风格：
/// - 大号默认字体
/// - 高对比度颜色
/// - 简单的 Material Design
class ElderlySpeechApp extends StatelessWidget {
  final AppConfig appConfig;

  const ElderlySpeechApp({super.key, required this.appConfig});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '语音转文字',
      debugShowCheckedModeBanner: false,

      // ==================== 主题配置 ====================
      theme: ThemeData(
        // 全局默认字号放大
        textTheme: const TextTheme(
          bodyLarge: TextStyle(fontSize: 20),
          bodyMedium: TextStyle(fontSize: 18),
          bodySmall: TextStyle(fontSize: 16),
        ),
        // 高对比度配色
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        // 按钮样式
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(80, 52),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        // 使用 Material 3
        useMaterial3: true,
      ),

      // ==================== 路由 ====================
      home: HomePage(appConfig: appConfig),
    );
  }
}
