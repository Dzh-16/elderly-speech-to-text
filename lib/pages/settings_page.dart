import 'package:flutter/material.dart';
import '../models/recognition_mode.dart';
import '../utils/app_config.dart';

/// 设置页面
///
/// 提供识别模式切换、语言设置、隐私说明等功能。
/// 使用简单明了的列表布局，适合老人操作。
class SettingsPage extends StatefulWidget {
  final AppConfig appConfig;
  final RecognitionMode currentMode;

  const SettingsPage({
    super.key,
    required this.appConfig,
    required this.currentMode,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late RecognitionMode _selectedMode;
  late String _selectedLanguage;
  late bool _saveTranscript;

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.currentMode;
    _selectedLanguage = widget.appConfig.language;
    _saveTranscript = widget.appConfig.saveTranscript;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '设置',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.grey.shade900,
        elevation: 0,
      ),
      backgroundColor: Colors.grey.shade50,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ==================== 识别模式 ====================
          _SectionTitle(title: '识别模式'),
          const SizedBox(height: 8),
          _buildModeCard(),

          const SizedBox(height: 24),

          // ==================== 语言设置 ====================
          _SectionTitle(title: '识别语言'),
          const SizedBox(height: 8),
          _buildLanguageCard(),

          const SizedBox(height: 24),

          // ==================== 数据保存 ====================
          _SectionTitle(title: '数据保存'),
          const SizedBox(height: 8),
          _buildSaveToggleCard(),

          const SizedBox(height: 24),

          // ==================== 在线 API 配置 ====================
          _SectionTitle(title: '在线 API'),
          const SizedBox(height: 8),
          _buildApiKeyCard(),

          const SizedBox(height: 24),

          // ==================== 隐私说明 ====================
          _SectionTitle(title: '隐私说明'),
          const SizedBox(height: 8),
          _buildPrivacyCard(),

          const SizedBox(height: 24),

          // ==================== 关于 ====================
          _SectionTitle(title: '关于'),
          const SizedBox(height: 8),
          _buildAboutCard(),

          const SizedBox(height: 40),

          // ==================== 返回按钮 ====================
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                // 保存设置
                widget.appConfig.setLanguage(_selectedLanguage);
                widget.appConfig.setSaveTranscript(_saveTranscript);
                Navigator.pop(context, _selectedMode);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              child: const Text('保存并返回'),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ==================== 识别模式卡片 ====================

  Widget _buildModeCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          RadioListTile<RecognitionMode>(
            title: Text(
              '离线识别',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade900,
              ),
            ),
            subtitle: Text(
              '语音不会上传，完全本地处理\n需要安装离线语音模型',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
            ),
            value: RecognitionMode.offline,
            groupValue: _selectedMode,
            onChanged: (mode) {
              setState(() => _selectedMode = mode!);
            },
            activeColor: Colors.green.shade600,
          ),
          const Divider(height: 1),
          RadioListTile<RecognitionMode>(
            title: Text(
              '在线识别',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade900,
              ),
            ),
            subtitle: Text(
              '语音发送到云端 API 进行识别\n准确率更高，但需要网络',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
            ),
            value: RecognitionMode.online,
            groupValue: _selectedMode,
            onChanged: (mode) {
              setState(() => _selectedMode = mode!);
            },
            activeColor: Colors.orange.shade600,
          ),
        ],
      ),
    );
  }

  // ==================== 语言选择卡片 ====================

  Widget _buildLanguageCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          RadioListTile<String>(
            title: Text(
              '中文普通话',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey.shade900),
            ),
            value: 'zh-CN',
            groupValue: _selectedLanguage,
            onChanged: (lang) {
              setState(() => _selectedLanguage = lang!);
            },
            activeColor: Colors.blue.shade600,
          ),
          const Divider(height: 1),
          RadioListTile<String>(
            title: Text(
              'English（英文）— 预留',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey.shade900),
            ),
            value: 'en-US',
            groupValue: _selectedLanguage,
            onChanged: (lang) {
              setState(() => _selectedLanguage = lang!);
            },
            activeColor: Colors.blue.shade600,
          ),
        ],
      ),
    );
  }

  // ==================== 保存转写开关 ====================

  Widget _buildSaveToggleCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SwitchListTile(
        title: Text(
          '保存文字记录',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey.shade900),
        ),
        subtitle: Text(
          _saveTranscript ? '当前：开启（转写内容将被保存）' : '当前：关闭（转写内容不会保存）',
          style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
        ),
        value: _saveTranscript,
        onChanged: (value) {
          setState(() => _saveTranscript = value);
        },
        activeColor: Colors.blue.shade600,
      ),
    );
  }

  // ==================== API Key 配置 ====================

  Widget _buildApiKeyCard() {
    final hasKey = widget.appConfig.onlineApiKey != null &&
        widget.appConfig.onlineApiKey!.isNotEmpty;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'API Key 状态',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey.shade900),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  hasKey ? Icons.check_circle : Icons.warning_amber,
                  color: hasKey ? Colors.green.shade600 : Colors.orange.shade600,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  hasKey ? '已配置' : '未配置',
                  style: TextStyle(
                    fontSize: 18,
                    color: hasKey ? Colors.green.shade700 : Colors.orange.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '在 .env 文件中设置 ONLINE_ASR_API_KEY\n'
              '或通过 --dart-define 编译参数传入\n'
              '详细说明见 README.md',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== 隐私说明 ====================

  Widget _buildPrivacyCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shield, color: Colors.blue, size: 24),
                SizedBox(width: 8),
                Text(
                  '隐私保护',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            SizedBox(height: 12),
            _PrivacyItem(
              icon: Icons.phone_android,
              text: '离线模式下，语音完全在本地处理，不会上传到任何服务器',
            ),
            SizedBox(height: 8),
            _PrivacyItem(
              icon: Icons.cloud,
              text: '在线模式下，语音会发送到云端 API 进行识别',
            ),
            SizedBox(height: 8),
            _PrivacyItem(
              icon: Icons.mic_off,
              text: '默认不保存任何录音文件',
            ),
            SizedBox(height: 8),
            _PrivacyItem(
              icon: Icons.text_snippet,
              text: '默认不保存转写文本记录',
            ),
            SizedBox(height: 8),
            _PrivacyItem(
              icon: Icons.security,
              text: 'API Key 不会包含在应用代码中，通过安全方式配置',
            ),
          ],
        ),
      ),
    );
  }

  // ==================== 关于 ====================

  Widget _buildAboutCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '语音转文字助手',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.grey.shade900),
            ),
            const SizedBox(height: 8),
            Text(
              '版本：1.0.0\n'
              '专为听力障碍老人设计\n'
              '将对方说的话实时转成大号文字显示',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== 辅助组件 ====================

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade700,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _PrivacyItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PrivacyItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 15, color: Colors.grey.shade700, height: 1.4),
          ),
        ),
      ],
    );
  }
}
