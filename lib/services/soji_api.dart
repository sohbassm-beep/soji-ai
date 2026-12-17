import 'dart:convert';
import 'package:http/http.dart' as http;

class SojiApiException implements Exception {
  final String message;
  const SojiApiException(this.message);
  @override
  String toString() => message;
}

class SojiApi {
  static const String baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  Future<String> ask(String message) async {
    if (baseUrl.trim().isEmpty) {
      throw const SojiApiException(
        'آدرس سرور تنظیم نشده؛ هنوز مغز سوجی به برنامه وصل نیست.',
      );
    }

    final uri = Uri.parse(
      '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat',
    );

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'message': message}),
          )
          .timeout(const Duration(seconds: 45));

      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {
        // Keep the friendly fallback below for non-JSON responses.
      }

      if (response.statusCode == 200) {
        final reply = data['reply'];
        if (reply is String && reply.trim().isNotEmpty) return reply.trim();
        throw const SojiApiException('پاسخ خالی از سرور دریافت شد.');
      }

      final serverMessage = data['error'];
      if (serverMessage is String && serverMessage.isNotEmpty) {
        throw SojiApiException(serverMessage);
      }
      if (response.statusCode == 429) {
        throw const SojiApiException(
          'سهمیه رایگان فعلاً پر شده؛ کمی بعد دوباره امتحان کن.',
        );
      }
      throw SojiApiException('سرور خطای ${response.statusCode} برگرداند.');
    } on SojiApiException {
      rethrow;
    } catch (_) {
      throw const SojiApiException(
        'به سرور سوجی وصل نشدم؛ اینترنت و آدرس سرور را بررسی کن.',
      );
    }
  }
}
