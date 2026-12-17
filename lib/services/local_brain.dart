import 'dart:io';
import 'package:dio/dio.dart';
import 'package:llama_flutter_android/llama_flutter_android.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SojiLocalBrain {
  static const modelUrl = 'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf';
  static const modelName = 'qwen2.5-1.5b-instruct-q4_k_m.gguf';
  static const historyKey = 'soji_local_history_v1';
  static const systemPrompt = 'You are SOJI AI, a helpful Persian-speaking personal assistant. Always answer naturally in Persian unless the user asks for another language. Be honest about uncertainty. Keep answers clear and useful.';

  final LlamaController _controller = LlamaController();
  final Dio _dio = Dio();
  final List<ChatMessage> _history = [];
  bool isLoaded = false;

  Future<File> get _modelFile async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/$modelName');
  }

  Future<bool> hasModel() async => (await _modelFile).exists();

  Future<void> restoreMemory() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(historyKey) ?? [];
    _history
      ..clear()
      ..addAll(saved.map((line) {
        final split = line.indexOf('|');
        if (split < 0) return ChatMessage(role: 'user', content: line);
        return ChatMessage(role: line.substring(0, split), content: line.substring(split + 1));
      }));
  }

  Future<void> _saveMemory() async {
    final prefs = await SharedPreferences.getInstance();
    final recent = _history.length > 16 ? _history.sublist(_history.length - 16) : _history;
    await prefs.setStringList(historyKey, recent.map((m) => '${m.role}|${m.content}').toList());
  }

  Future<void> downloadModel({required void Function(int received, int total) onProgress}) async {
    final file = await _modelFile;
    await file.parent.create(recursive: true);
    if (await file.exists()) await file.delete();
    try {
      await _dio.download(
        modelUrl, file.path, deleteOnError: true,
        options: Options(followRedirects: true, receiveTimeout: const Duration(minutes: 30)),
        onReceiveProgress: onProgress,
      );
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  Future<void> loadModel() async {
    final file = await _modelFile;
    if (!await file.exists()) throw Exception('مدل هنوز دانلود نشده است.');
    await _controller.loadModel(modelPath: file.path, threads: 4, contextSize: 2048, gpuLayers: 0);
    isLoaded = true;
    await restoreMemory();
  }

  Future<String> ask(String prompt, {required void Function(String partial) onToken}) async {
    if (!isLoaded) throw Exception('ابتدا مدل SOJI را بارگذاری کن.');
    final messages = <ChatMessage>[
      ChatMessage(role: 'system', content: systemPrompt),
      ..._history,
      ChatMessage(role: 'user', content: prompt),
    ];
    final output = StringBuffer();
    await for (final token in _controller.generateChat(
      messages: messages, template: 'chatml', temperature: 0.7, maxTokens: 384,
    )) {
      output.write(token);
      onToken(output.toString());
    }
    final answer = output.toString().trim();
    if (answer.isEmpty) throw Exception('مدل پاسخ متنی تولید نکرد.');
    _history.add(ChatMessage(role: 'user', content: prompt));
    _history.add(ChatMessage(role: 'assistant', content: answer));
    await _saveMemory();
    return answer;
  }

  Future<void> clearMemory() async {
    _history.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(historyKey);
    if (isLoaded) await _controller.clearContext();
  }

  Future<void> dispose() async => _controller.dispose();
}
