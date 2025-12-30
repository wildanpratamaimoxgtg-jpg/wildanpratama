import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  try {
    // Mencoba load .env (opsional, tidak akan bikin crash jika gagal)
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('Info: .env tidak ditemukan, menggunakan manual key.');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gemini 2.5 Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // =========================================================
  // 🟢 AREA WAJIB ISI: MASUKKAN API KEY ANDA DI BAWAH INI
  // =========================================================
  final String manualApiKey = "AIzaSyBN4TpXpfD6OdCAaD0LWtRp7JhdFE0t9r8"; 
  
  // Model sesuai data yang Anda temukan:
  final String modelName = 'gemini-2.5-flash'; 
  // =========================================================

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  
  GenerativeModel? _model;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeModel();
  }

  void _initializeModel() {
    // Cek apakah key manual sudah diisi
    String apiKey = manualApiKey;

    // Jika manual kosong, coba cari di .env
    if (apiKey.isEmpty || apiKey.contains("AIzaSyBN4TpXpfD6OdCAaD0LWtRp7JhdFE0t9r8")) {
      apiKey = dotenv.env['GEMINI_API_KEY'] ?? "";
    }

    if (apiKey.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _messages.add({
            'role': 'ai',
            'text': '⛔ ERROR: API Key Kosong.\n\n'
                    'Silakan buka main.dart baris ke-43 dan tempel API Key Anda di variabel "manualApiKey".'
          });
        });
      });
      return;
    }

    try {
      _model = GenerativeModel(
        model: modelName,
        apiKey: apiKey,
      );
      debugPrint('✅ Sukses! Model $modelName siap digunakan.');
    } catch (e) {
      debugPrint('❌ Error inisialisasi: $e');
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    if (_model == null) {
      _initializeModel(); // Coba init ulang
      if (_model == null) {
        setState(() {
           _messages.add({'role': 'ai', 'text': 'Error: Model belum siap. Cek API Key.'});
        });
        return;
      }
    }

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isLoading = true;
    });
    
    _messageController.clear();
    _scrollToBottom();

    try {
      final response = await _model!.generateContent([Content.text(text)]);
      
      if (mounted) {
        setState(() {
          _messages.add({
            'role': 'ai', 
            'text': response.text ?? 'Tidak ada balasan dari AI.'
          });
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add({'role': 'ai', 'text': 'Gagal mengirim pesan: $e'});
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(modelName, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Text(
                      'Mulai chat sekarang...',
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isLoading && index == _messages.length) {
                        return const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      
                      final msg = _messages[index];
                      final isUser = msg['role'] == 'user';
                      
                      return Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.8,
                          ),
                          decoration: BoxDecoration(
                            color: isUser 
                                ? Colors.blueAccent 
                                : Colors.grey[300],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            msg['text']!,
                            style: TextStyle(
                              color: isUser ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Ketik pesan...',
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 10),
                FloatingActionButton(
                  onPressed: _isLoading ? null : _sendMessage,
                  backgroundColor: Colors.blueAccent,
                  child: const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}