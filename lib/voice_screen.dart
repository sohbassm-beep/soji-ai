import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'services/soji_api.dart';
import 'widgets/hologram_face.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final stt.SpeechToText speech = stt.SpeechToText();
  final FlutterTts tts = FlutterTts();
  final SojiApi api = SojiApi();

  String state = 'آماده‌ام';
  String heard = '';
  String answer = '';
  bool ready = false, busy = false, speaking = false;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    ready = await speech.initialize(
      onStatus: (status) {
        if (mounted && status == 'notListening' && !busy && !speaking) {
          setState(() => state = 'برای صحبت لمس کن');
        }
      },
      onError: (_) {
        if (mounted) setState(() => state = 'میکروفون در دسترس نیست');
      },
    );
    await tts.setLanguage('fa-IR');
    await tts.setPitch(1.25);
    await tts.setSpeechRate(0.48);
    await tts.setVolume(1);
    if (mounted) {
      setState(() => state =
          ready ? 'برای صحبت لمس کن' : 'تشخیص گفتار فارسی پشتیبانی نشد');
    }
  }

  Future<void> _listen() async {
    if (!ready || busy || speaking) return;
    setState(() {
      state = 'گوش می‌کنم...';
      heard = '';
      answer = '';
    });
    await speech.listen(
      localeId: 'fa_IR',
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 2),
      onResult: (result) {
        if (!mounted) return;
        setState(() => heard = result.recognizedWords);
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          _ask(result.recognizedWords.trim());
        }
      },
    );
  }

  Future<void> _ask(String text) async {
    if (busy) return;
    busy = true;
    await speech.stop();
    setState(() => state = 'فکر می‌کنم...');
    try {
      final result = await api.ask(text);
      if (!mounted) return;
      answer = result;
      setState(() {
        state = 'دارم جواب می‌دم...';
        speaking = true;
      });
      await tts.speak(result);
    } catch (error) {
      final message = error is SojiApiException
          ? error.message
          : 'ارتباط با سرور برقرار نشد.';
      if (mounted) {
        setState(() {
          state = message;
          answer = message;
          speaking = true;
        });
      }
      await tts.speak(message);
    } finally {
      speaking = false;
      busy = false;
      if (mounted) setState(() => state = 'برای ادامه لمس کن');
    }
  }

  Future<void> _stop() async {
    await speech.stop();
    await tts.stop();
    speaking = false;
    busy = false;
    if (mounted) setState(() => state = 'متوقف شد؛ لمس کن');
  }

  void _tap() {
    if (busy || speaking) {
      _stop();
    } else {
      _listen();
    }
  }

  @override
  void dispose() {
    speech.stop();
    tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _tap,
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 30),
                      const Text(
                        'SOJI AI',
                        style: TextStyle(
                          color: Color(0xFF7AF6FF),
                          letterSpacing: 7,
                          fontSize: 20,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(height: 30),
                      HologramFace(
                        mode: speaking
                            ? 'speaking'
                            : (busy ? 'thinking' : 'listening'),
                      ),
                      const SizedBox(height: 34),
                      Text(
                        state,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF8BEAF0),
                          fontSize: 17,
                        ),
                      ),
                      if (heard.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            heard,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      if (answer.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 8,
                          ),
                          child: Text(
                            answer,
                            textAlign: TextAlign.center,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      const SizedBox(height: 32),
                      const Text(
                        'برای صحبت یا قطع پاسخ، صفحه را لمس کن',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
