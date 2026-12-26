import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'session.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, [this.statusCode]);

  bool get unauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class ApiClient {
  static const Duration _timeout = Duration(seconds: 20);

  static Future<dynamic> get(String path) => _send('GET', path);

  static Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body: body);

  static Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _send('PUT', path, body: body);

  static Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Gửi yêu cầu hủy đăng ký lớp kèm lý do (trung tâm duyệt mới thực sự hủy).
  static Future<dynamic> yeuCauHuyDangKy(int ghiDanhId, String lyDo) =>
      post('/client/dang-ky/$ghiDanhId/yeu-cau-huy', {'ly_do': lyDo});

  /// Danh sách yêu cầu hủy đăng ký của học viên (chờ duyệt / đã duyệt / từ chối).
  static Future<List<dynamic>> getYeuCauHuyDangKy() async {
    final raw = await get('/client/yeu-cau-huy');
    return raw is List ? raw : const [];
  }

  static Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${Session.baseUrl}$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=utf-8',
    };
    final hadAuth = Session.token != null && Session.token!.isNotEmpty;
    if (hadAuth) {
      headers['Authorization'] = 'Bearer ${Session.token}';
    }

    http.Response response;
    try {
      if (method == 'POST') {
        response = await http
            .post(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(_timeout);
      } else if (method == 'PUT') {
        response = await http
            .put(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(_timeout);
      } else if (method == 'DELETE') {
        response = await http.delete(uri, headers: headers).timeout(_timeout);
      } else {
        response = await http.get(uri, headers: headers).timeout(_timeout);
      }
    } on TimeoutException {
      throw const ApiException(
        'Máy chủ không phản hồi. Kiểm tra kết nối mạng và địa chỉ API.',
      );
    } catch (_) {
      throw const ApiException(
        'Không kết nối được máy chủ. Kiểm tra mạng và địa chỉ API.',
      );
    }

    final rawBody = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (rawBody.trim().isEmpty) return null;
      return jsonDecode(rawBody);
    }

    var message = 'Lỗi máy chủ (${response.statusCode})';
    try {
      final data = jsonDecode(rawBody);
      if (data is Map && data['message'] != null) {
        message = data['message'].toString();
      }
    } catch (_) {
      // Giữ thông báo mặc định nếu body không phải JSON.
    }
    if (response.statusCode == 401 && hadAuth) {
      await Session.expireSession();
    }
    throw ApiException(message, response.statusCode);
  }
}
