import 'package:flutter/material.dart';
import '../models/recognition_mode.dart';

/// 当前识别模式指示器
///
/// 在主页面顶部显示当前的识别模式（离线/在线）、识别状态和音量波形。
/// 在线模式下使用醒目的颜色提醒用户音频会上传。
class ModeIndicator extends StatelessWidget {
  final RecognitionMode mode;
  final bool isListening;
  final double volume; // 0.0 ~ 1.0

  const ModeIndicator({
    super.key,
    required this.mode,
    this.isListening = false,
    this.volume = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final isOnline = mode == RecognitionMode.online;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: isOnline ? Colors.orange.shade50 : Colors.green.shade50,
        border: Border(
          bottom: BorderSide(
            color: isOnline ? Colors.orange.shade200 : Colors.green.shade200,
            width: 2,
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isOnline ? Icons.cloud : Icons.phone_android,
                size: 24,
                color: isOnline ? Colors.orange.shade700 : Colors.green.shade700,
              ),
              const SizedBox(width: 10),
              Text(
                '当前：${mode.label}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isOnline ? Colors.orange.shade900 : Colors.green.shade900,
                ),
              ),
            ],
          ),
          if (isOnline)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '⚠ 音频将上传至云端进行识别',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.orange.shade700,
                ),
              ),
            ),
          if (isListening) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ListeningDot(),
                const SizedBox(width: 10),
                Text(
                  '正在听...',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade600,
                  ),
                ),
                const SizedBox(width: 10),
                _VolumeBars(volume: volume),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 音量柱 — 8 根竖条随音量跳动，直观反馈麦克风是否在工作
class _VolumeBars extends StatelessWidget {
  final double volume;

  const _VolumeBars({required this.volume});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(8, (i) {
        // 每根柱子的高度由 volume 决定，加一些随机偏移模拟波形
        final base = volume.clamp(0.0, 1.0);
        final variation = (i / 7.0) * 0.3;
        final height = (base * 0.7 + variation).clamp(0.08, 1.0);

        return Container(
          width: 3,
          height: 4 + 16 * height,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            color: _barColor(volume),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  Color _barColor(double volume) {
    if (volume < 0.15) return Colors.green.shade300;
    if (volume < 0.4) return Colors.lightGreen.shade400;
    if (volume < 0.7) return Colors.orange.shade400;
    return Colors.red.shade500;
  }
}

/// 闪烁的红点，表示正在识别
class _ListeningDot extends StatefulWidget {
  @override
  State<_ListeningDot> createState() => _ListeningDotState();
}

class _ListeningDotState extends State<_ListeningDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(
              Colors.red.shade400,
              Colors.red.shade700,
              _controller.value,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withOpacity(0.4 * _controller.value),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        );
      },
    );
  }
}
