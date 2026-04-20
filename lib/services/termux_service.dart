import 'package:flutter/services.dart';

enum TermuxResultType { launched, clipboard, opened, notInstalled, error }

class TermuxResult {
  final TermuxResultType type;
  final String? errorMessage;

  const TermuxResult(this.type, {this.errorMessage});

  bool get success =>
      type == TermuxResultType.launched ||
      type == TermuxResultType.clipboard ||
      type == TermuxResultType.opened;

  // True when password was placed in clipboard (no sshpass) so user pastes it
  bool get passwordInClipboard =>
      type == TermuxResultType.clipboard || type == TermuxResultType.opened;
}

class TermuxService {
  static const _channel = MethodChannel('com.termuxssh.app/termux');

  static Future<TermuxResult> launchSsh({
    required String host,
    required int port,
    required String username,
    String password = '',
  }) async {
    try {
      final code = await _channel.invokeMethod<String>('launchSsh', {
        'host': host,
        'port': port,
        'username': username,
        'password': password,
      });
      return _parse(code ?? 'error');
    } on PlatformException catch (e) {
      return TermuxResult(TermuxResultType.error, errorMessage: e.message);
    }
  }

  static TermuxResult _parse(String code) {
    switch (code) {
      case 'launched':
        return const TermuxResult(TermuxResultType.launched);
      case 'clipboard':
        return const TermuxResult(TermuxResultType.clipboard);
      case 'opened':
        return const TermuxResult(TermuxResultType.opened);
      case 'not_installed':
        return const TermuxResult(TermuxResultType.notInstalled);
      default:
        return TermuxResult(TermuxResultType.error, errorMessage: code);
    }
  }
}
