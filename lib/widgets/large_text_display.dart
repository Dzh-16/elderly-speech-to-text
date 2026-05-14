import 'package:flutter/material.dart';
import '../models/transcript_segment.dart';

/// 大字幕显示组件
///
/// 以大号字体实时显示转写结果，支持自动滚动到最新内容。
/// 专为老人设计：高对比度、大字体、简洁排版。
class LargeTextDisplay extends StatelessWidget {
  /// 转写文本片段列表
  final List<TranscriptSegment> segments;

  /// 字体大小
  final double fontSize;

  /// 是否为空状态
  final bool isEmpty;

  const LargeTextDisplay({
    super.key,
    required this.segments,
    required this.fontSize,
    this.isEmpty = true,
  });

  @override
  Widget build(BuildContext context) {
    if (isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.mic_none,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 20),
            Text(
              '点击「开始」按钮\n将对方说的话转为文字',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                color: Colors.grey.shade500,
                height: 1.6,
              ),
            ),
          ],
        ),
      );
    }

    // 构建显示文本：将所有片段拼接起来
    final displayText = segments.map((s) => s.text).join();

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: SingleChildScrollView(
        reverse: true, // 自动滚动到最新内容
        padding: const EdgeInsets.all(8),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            displayText,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade900,
              height: 1.8,
              letterSpacing: 1.5,
              // 使用系统默认字体，确保可读性
            ),
          ),
        ),
      ),
    );
  }
}
