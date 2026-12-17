import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/local_brain.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final SojiLocalBrain brain = SojiLocalBrain();
  final FlutterTts tts = FlutterTts();
  final TextEditingController input = TextEditingController();
  final ScrollController scroll = ScrollController();
  final List<Map<String, String>> messages = [];
  String status = 'در حال بررسی مدل محلی...';
  bool downloading = false, loading = false, busy = false;
  double downloadProgress = 0;
  bool modelExists = false, modelLoaded = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await tts.setLanguage('fa-IR');
    await tts.setSpeechRate(0.47);
    modelExists = await brain.hasModel();
    if (!mounted) return;
    if (modelExists) {
      setState(() => status = 'مدل روی گوشی پیدا شد؛ در حال بارگذاری...');
      await _loadModel();
    } else {
      setState(() => status = 'برای شروع، مغز محلی SOJI را دانلود کن.');
    }
  }

  Future<void> _download() async {
    if (downloading || loading) return;
    setState(() { downloading = true; status = 'در حال دانلود مدل حدود ۱٫۱۲ گیگابایتی...'; downloadProgress = 0; });
    try {
      await brain.downloadModel(onProgress: (received, total) {
        if (!mounted) return;
        setState(() {
          if (total > 0) downloadProgress = received / total;
          status = total > 0 ? 'دانلود مدل: ${(downloadProgress * 100).toStringAsFixed(0)}٪' : 'در حال دانلود مدل...';
        });
      });
      modelExists = true;
      if (mounted) setState(() => status = 'دانلود کامل شد؛ در حال آماده‌سازی مغز...');
      await _loadModel();
    } catch (_) {
      if (mounted) setState(() => status = 'دانلود ناموفق بود. اینترنت و فضای خالی را بررسی کن.');
    } finally {
      if (mounted) setState(() => downloading = false);
    }
  }

  Future<void> _loadModel() async {
    if (loading) return;
    setState(() { loading = true; status = 'در حال بارگذاری مدل روی گوشی...'; });
    try {
      await brain.loadModel();
      modelLoaded = true;
      if (mounted) setState(() => status = 'SOJI آماده است؛ مکالمه کاملاً محلی است.');
    } catch (e) {
      if (mounted) setState(() => status = 'بارگذاری مدل انجام نشد: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _send() async {
    final text = input.text.trim();
    if (text.isEmpty || busy || !modelLoaded) return;
    input.clear();
    setState(() {
      messages.add({'role': 'user', 'text': text});
      messages.add({'role': 'assistant', 'text': ''});
      busy = true;
    });
    _scrollDown();
    try {
      final answer = await brain.ask(text, onToken: (value) {
        if (!mounted) return;
        setState(() => messages[messages.length - 1]['text'] = value);
        _scrollDown();
      });
      if (mounted) setState(() => messages[messages.length - 1]['text'] = answer);
    } catch (e) {
      if (mounted) setState(() => messages[messages.length - 1]['text'] = 'خطا: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    });
  }

  Future<void> _speak(String text) async {
    if (text.trim().isNotEmpty) await tts.speak(text);
  }

  Future<void> _clearMemory() async {
    await brain.clearMemory();
    if (mounted) setState(() { messages.clear(); status = 'حافظه مکالمه پاک شد.'; });
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    tts.stop();
    brain.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: const Color(0xFF07131D),
      title: const Text('SOJI AI', style: TextStyle(color: Color(0xFF7AF6FF), letterSpacing: 3, fontWeight: FontWeight.w600)),
      actions: [IconButton(tooltip: 'پاک کردن حافظه', onPressed: modelLoaded ? _clearMemory : null, icon: const Icon(Icons.delete_sweep_outlined))],
    ),
    body: Column(children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        color: const Color(0xFF0A1D29),
        child: Column(children: [
          Text(status, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF9CECF2))),
          if (downloading) Padding(
            padding: const EdgeInsets.only(top: 10),
            child: LinearProgressIndicator(value: downloadProgress == 0 ? null : downloadProgress),
          ),
          if (!modelExists && !downloading) Padding(
            padding: const EdgeInsets.only(top: 10),
            child: FilledButton.icon(onPressed: _download, icon: const Icon(Icons.download), label: const Text('دانلود مغز SOJI (حدود ۱٫۱۲ گیگابایت)')),
          ),
          if (modelExists && !modelLoaded && !loading && !downloading)
            FilledButton(onPressed: _loadModel, child: const Text('بارگذاری مغز SOJI')),
        ]),
      ),
      Expanded(child: messages.isEmpty
        ? const Center(child: Padding(
            padding: EdgeInsets.all(28),
            child: Text('سلام! من SOJI AI هستم.\nبعد از دانلود مدل، بدون اتصال به سرور با من گفتگو کن.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.8)),
          ))
        : ListView.builder(
            controller: scroll, padding: const EdgeInsets.all(14), itemCount: messages.length,
            itemBuilder: (context, index) {
              final item = messages[index];
              final isUser = item['role'] == 'user';
              final text = item['text'] ?? '';
              return Align(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 330),
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: isUser ? const Color(0xFF123C4B) : const Color(0xFF14232D), borderRadius: BorderRadius.circular(16)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(text, style: const TextStyle(fontSize: 15, height: 1.7)),
                    if (!isUser && text.isNotEmpty) IconButton(visualDensity: VisualDensity.compact, onPressed: () => _speak(text), icon: const Icon(Icons.volume_up, size: 19, color: Color(0xFF7AF6FF))),
                  ]),
                ),
              );
            },
          )),
      SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(children: [
          Expanded(child: TextField(
            controller: input, enabled: modelLoaded && !busy, textDirection: TextDirection.rtl, minLines: 1, maxLines: 4,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: modelLoaded ? 'پیامت را بنویس...' : 'ابتدا مدل را دانلود و بارگذاری کن',
              filled: true, fillColor: const Color(0xFF10202B),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          )),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: modelLoaded && !busy ? _send : null, icon: const Icon(Icons.send_rounded)),
        ]),
      )),
    ]),
  );
}
