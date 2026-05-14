import 'package:flutter/material.dart';

/// 识别控制按钮栏
///
/// 提供「开始」「暂停」「清空」「字体+」「字体-」「设置」六个控制按钮。
/// 按钮设计为老人友好：大尺寸、高对比度、带有文字说明。
class ControlButtons extends StatelessWidget {
  final bool isListening;
  final bool isInitialized;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onClear;
  final VoidCallback onFontIncrease;
  final VoidCallback onFontDecrease;
  final VoidCallback onSettings;

  const ControlButtons({
    super.key,
    required this.isListening,
    required this.isInitialized,
    required this.onStart,
    required this.onPause,
    required this.onClear,
    required this.onFontIncrease,
    required this.onFontDecrease,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 第一行：主要操作
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _PrimaryButton(
                  label: '开始',
                  icon: Icons.mic,
                  color: Colors.green,
                  enabled: !isListening,
                  onTap: onStart,
                ),
                _PrimaryButton(
                  label: '暂停',
                  icon: Icons.pause,
                  color: Colors.orange,
                  enabled: isListening,
                  onTap: onPause,
                ),
                _PrimaryButton(
                  label: '清空',
                  icon: Icons.delete_outline,
                  color: Colors.red,
                  enabled: true,
                  onTap: onClear,
                ),
              ],
            ),
            const SizedBox(height: 8),
            // 第二行：辅助操作
            Row(
              children: [
                Expanded(child: _SecondaryButton(label: '字体＋', onTap: onFontIncrease)),
                const SizedBox(width: 8),
                Expanded(child: _SecondaryButton(label: '字体－', onTap: onFontDecrease)),
                const SizedBox(width: 8),
                Expanded(child: _SecondaryButton(label: '设置', icon: Icons.settings, onTap: onSettings)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 主要操作按钮（开始、暂停、清空）
class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = enabled;
    return SizedBox(
      width: 100,
      height: 72,
      child: ElevatedButton(
        onPressed: isActive ? onTap : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: isActive ? color : Colors.grey.shade300,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade200,
          disabledForegroundColor: Colors.grey.shade400,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: isActive ? 3 : 0,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

/// 辅助操作按钮（字体、设置）
class _SecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  const _SecondaryButton({
    required this.label,
    this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.grey.shade700,
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
