import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'session.dart';

/// Mở đường dẫn tài liệu (tương đối theo máy chủ API hoặc tuyệt đối) trong trình duyệt.
Future<void> openLearningLink(BuildContext context, String? path) async {
  final resolved = Session.resolveUrl(path);
  final messenger = ScaffoldMessenger.of(context);
  if (resolved.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Tài liệu này chưa có đường dẫn để mở.')),
    );
    return;
  }
  try {
    final uri = Uri.parse(resolved);
    final ok = await launchUrl(uri, mode: LaunchMode.platformDefault);
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Không mở được tài liệu. Vui lòng thử lại.')),
      );
    }
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Không mở được đường dẫn tài liệu.')),
    );
  }
}
