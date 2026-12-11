import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:ai_vlog_app/config/app_config.dart';
import 'package:ai_vlog_app/global/storage/preferences_store.dart';
import 'package:ai_vlog_app/resources/app_haptics.dart';
import 'package:ai_vlog_app/resources/app_tokens.dart';
import 'package:ai_vlog_app/widgets/common/ambient_mist_scaffold.dart';
import 'package:ai_vlog_app/widgets/common/floating_morphing_sheet.dart';
import 'package:ai_vlog_app/widgets/common/tactile_button.dart';

Future<void> showServerConfigSheet(
  BuildContext context, {
  VoidCallback? onSaved,
}) async {
  PreferencesStore store;
  try {
    store = context.read<PreferencesStore>();
  } catch (_) {
    store = PreferencesStore();
  }
  await showMorphingSheet<void>(
    context,
    title: '后端服务器地址',
    builder: (ctx, _) => _ServerConfigBody(
      store: store,
      onSaved: () {
        Navigator.pop(ctx);
        onSaved?.call();
      },
    ),
  );
}

class _ServerConfigBody extends StatefulWidget {
  const _ServerConfigBody({required this.store, required this.onSaved});
  final PreferencesStore store;
  final VoidCallback onSaved;

  @override
  State<_ServerConfigBody> createState() => _ServerConfigBodyState();
}

class _ServerConfigBodyState extends State<_ServerConfigBody> {
  late final TextEditingController _controller = TextEditingController(
    text: AppConfig.apiBaseUrl,
  );
  bool _testing = false;
  bool _saving = false;
  String? _statusText;
  bool _statusOk = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _normalizedValidUrl() {
    final raw = _controller.text.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty) {
      return null;
    }
    return raw;
  }

  Future<void> _testConnection() async {
    final url = _normalizedValidUrl();
    if (url == null) {
      setState(() {
        _statusOk = false;
        _statusText = '请输入合法的 http:// 或 https:// 地址';
      });
      return;
    }
    setState(() {
      _testing = true;
      _statusText = null;
    });
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ),
    );
    try {
      final resp = await dio.get<Object?>('$url/health');
      if (!mounted) return;
      if (resp.statusCode == 200) {
        AppHaptics.l1();
        final data = resp.data;
        final mode = data is Map ? '${data['director_mode'] ?? 'ok'}' : 'ok';
        setState(() {
          _statusOk = true;
          _statusText = '✓ 连接成功（$mode）';
        });
      } else {
        setState(() {
          _statusOk = false;
          _statusText = '连接异常：HTTP ${resp.statusCode}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusOk = false;
          _statusText = '连接失败：$e';
        });
      }
    } finally {
      dio.close(force: true);
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    final url = _normalizedValidUrl();
    if (url == null) {
      setState(() {
        _statusOk = false;
        _statusText = '请输入合法的 http:// 或 https:// 地址';
      });
      return;
    }
    setState(() => _saving = true);
    try {
      final valueToPersist = url == AppConfig.defaultApiBaseUrl ? null : url;
      await widget.store.writeApiBaseUrl(valueToPersist);
      AppConfig.setApiBaseUrl(url);
      if (!mounted) return;
      AppHaptics.l2();
      showMistToast(context, '后端地址已保存：$url');
      widget.onSaved();
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusOk = false;
          _statusText = '保存失败：$e';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        '真机调试请填写运行后端的 Mac 局域网 IP（如 http://192.168.1.10:8000），并确保后端使用 --host 0.0.0.0 启动。',
        style: TextStyle(fontSize: 12, color: AppTokens.muted, height: 1.45),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _controller,
        keyboardType: TextInputType.url,
        autocorrect: false,
        decoration: const InputDecoration(
          labelText: '后端 API 地址',
          hintText: '例如 http://192.168.1.10:8000',
        ),
      ),
      if (_statusText != null) ...[
        const SizedBox(height: 8),
        Text(
          _statusText!,
          style: TextStyle(
            fontSize: 12,
            color: _statusOk ? const Color(0xff127a62) : const Color(0xffd65a4f),
          ),
        ),
      ],
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _testing || _saving ? null : _testConnection,
              child: Text(_testing ? '测试中…' : '测试连接'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              onPressed: _testing || _saving
                  ? null
                  : () {
                      _controller.text = AppConfig.defaultApiBaseUrl;
                      setState(() => _statusText = null);
                    },
              child: const Text('恢复默认'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TactileButton(
        label: _saving ? '保存中…' : '保存并生效',
        dark: true,
        onTap: _testing || _saving ? null : _save,
      ),
    ],
  );
}
