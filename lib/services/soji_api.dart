import 'dart:convert';
import 'package:http/http.dart' as http;

class SojiApi {
  static const String baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');
  Future<String> ask(String message) async {
    if (baseUrl.isEmpty) throw Exception('API_BASE_URL is not configured');
    final response = await http.post(Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'message': message}),
    ).timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) throw Exception('Server error');
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return (data['reply'] as String?) ?? 'پاسخی دریافت نکردم.';
  }
}
