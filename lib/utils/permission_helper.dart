import 'package:permission_handler/permission_handler.dart';

/// 权限辅助工具
class PermissionHelper {
  /// 请求麦克风权限
  /// 返回 true 表示已授权
  Future<bool> requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  /// 检查麦克风权限状态
  Future<bool> checkMicrophonePermission() async {
    final status = await Permission.microphone.status;
    return status.isGranted;
  }

  /// 打开应用设置（用户之前拒绝了权限）
  Future<bool> openAppSettings() async {
    return openAppSettings();
  }

  /// 检查权限是否被永久拒绝
  Future<bool> isMicrophonePermanentlyDenied() async {
    final status = await Permission.microphone.status;
    return status.isPermanentlyDenied;
  }

  /// 获取权限状态的友好提示
  static String getPermissionHint(MicrophonePermissionState state) {
    switch (state) {
      case MicrophonePermissionState.notDetermined:
        return '需要麦克风权限来听取说话内容';
      case MicrophonePermissionState.denied:
        return '麦克风权限被拒绝，请在设置中开启';
      case MicrophonePermissionState.granted:
        return '麦克风权限已开启';
      case MicrophonePermissionState.permanentlyDenied:
        return '麦克风权限已被永久拒绝，请在系统设置中开启';
    }
  }
}

/// 简化的权限状态枚举
enum MicrophonePermissionState {
  notDetermined,
  denied,
  granted,
  permanentlyDenied,
}
