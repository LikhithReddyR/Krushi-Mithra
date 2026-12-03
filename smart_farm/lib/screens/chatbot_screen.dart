import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:smart_farm/services/chat_service.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_farm/services/auth_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text, 
    required this.isUser,
    required this.timestamp,
  });
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  // Voice Recognition
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _speechEnabled = false;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _loadChatHistory();
  }

  @override
  void dispose() {
    _speech.stop();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
        onError: (errorNotification) {
          if (mounted) {
            setState(() => _isListening = false);
            debugPrint('Speech error: ${errorNotification.errorMsg}');
          }
        },
      );
      if (mounted) {
        setState(() {
          _speechEnabled = available;
        });
      }
    } catch (e) {
      debugPrint('Speech initialization error: $e');
    }
  }

  String _getSpeechLocale() {
    final lang = TranslationService.currentLanguage.value.toLowerCase();
    if (lang.contains('kannada') || lang.contains('ಕನ್ನಡ')) {
      return 'kn_IN';
    } else if (lang.contains('hindi') || lang.contains('हिंदी')) {
      return 'hi_IN';
    } else if (lang.contains('tamil') || lang.contains('தமிழ்')) {
      return 'ta_IN';
    } else if (lang.contains('telugu') || lang.contains('తెలుగు')) {
      return 'te_IN';
    }
    return 'en_IN';
  }

  String _getLanguageDisplay() {
    final locale = _getSpeechLocale();
    if (locale == 'kn_IN') return 'Kannada (ಕನ್ನಡ)';
    if (locale == 'hi_IN') return 'Hindi (हिंदी)';
    if (locale == 'ta_IN') return 'Tamil (தமிழ்)';
    if (locale == 'te_IN') return 'Telugu (తెలుగు)';
    return 'English';
  }

  Future<void> _toggleListening() async {
    if (!_speechEnabled) {
      await _initSpeech();
      if (!_speechEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Voice recognition is not available or microphone permission is required.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }
    }

    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
    } else {
      final locale = _getSpeechLocale();
      try {
        setState(() => _isListening = true);
        await _speech.listen(
          onResult: (result) {
            if (mounted) {
              setState(() {
                _controller.text = result.recognizedWords;
                _controller.selection = TextSelection.fromPosition(
                  TextPosition(offset: _controller.text.length),
                );
                if (result.finalResult) {
                  _isListening = false;
                }
              });
            }
          },
          listenOptions: stt.SpeechListenOptions(
            listenMode: stt.ListenMode.dictation,
            cancelOnError: true,
            partialResults: true,
            localeId: locale,
          ),
        );
      } catch (e) {
        debugPrint('Error starting speech listen: $e');
        if (mounted) setState(() => _isListening = false);
      }
    }
  }

  Future<void> _loadChatHistory() async {
    setState(() => _isLoading = true);
    
    try {
      final uid = (await AuthService.getUserId()) ?? FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        await _loadInitialMessage();
        return;
      }

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('chat_history')
          .orderBy('timestamp', descending: false)
          .get();

      if (snapshot.docs.isNotEmpty) {
        if (mounted) {
          setState(() {
            _messages.addAll(snapshot.docs.map((doc) {
              final data = doc.data();
              return ChatMessage(
                text: data['text'] as String,
                isUser: data['isUser'] as bool,
                timestamp: (data['timestamp'] as Timestamp).toDate(),
              );
            }));
          });
          _scrollToBottom();
        }
      } else {
        await _loadInitialMessage();
      }
    } catch (e) {
      debugPrint('Error loading chat history: $e');
      await _loadInitialMessage();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadInitialMessage() async {
    String username = '';
    try {
      final savedName = await AuthService.getUserName();
      if (savedName != null && savedName.trim().isNotEmpty && savedName != 'Farmer') {
        username = savedName.trim();
      } else {
        final uid = (await AuthService.getUserId()) ?? FirebaseAuth.instance.currentUser?.uid;
        if (uid != null && uid.isNotEmpty) {
          final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
          if (doc.exists && doc.data() != null) {
            final name = doc.data()!['name'] as String?;
            if (name != null && name.trim().isNotEmpty) {
              username = name.trim();
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading username: $e');
    }

    if (mounted) {
      setState(() {
        String greeting = TranslationService.translate('hi_farmer');
        if (greeting.isEmpty) {
          greeting = 'Hello! I am your Agri assistant. How can I help you today?';
        }
        
        if (username.isNotEmpty) {
          if (greeting.toLowerCase().contains('farmer')) {
            greeting = greeting.replaceAll(RegExp('farmer', caseSensitive: false), username);
          } else {
            greeting = 'Hi $username! I am your Agri assistant. How can I help you today?';
          }
        }

        _messages.add(ChatMessage(
          text: greeting,
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
    }
  }

  void _sendMessage() async {
    // If microphone is still listening, stop it first
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    }

    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final uid = (await AuthService.getUserId()) ?? FirebaseAuth.instance.currentUser?.uid;
    final timestamp = DateTime.now();

    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true, timestamp: timestamp));
      _isLoading = true;
    });
    _controller.clear();
    _scrollToBottom();

    // Save user message to Firestore
    if (uid != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('chat_history')
          .add({
        'text': text,
        'isUser': true,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    final response = await _chatService.sendMessage(text);
    final cleanedResponse = _cleanText(response);
    final aiTimestamp = DateTime.now();
    
    if (mounted) {
      setState(() {
        _messages.add(ChatMessage(text: cleanedResponse, isUser: false, timestamp: aiTimestamp));
        _isLoading = false;
      });
      _scrollToBottom();
    }

    // Save AI response to Firestore
    if (uid != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('chat_history')
          .add({
        'text': cleanedResponse,
        'isUser': false,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  void _clearChatHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Chat History'),
        content: const Text('Are you sure you want to clear this conversation with Raitha Bandhu?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final uid = (await AuthService.getUserId()) ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('chat_history')
            .get();
        for (var doc in snap.docs) {
          await doc.reference.delete();
        }
      } catch (e) {
        debugPrint('Error clearing Firestore chat: $e');
      }
    }

    setState(() {
      _messages.clear();
    });
    _loadInitialMessage();
  }

  void _showLanguageSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final languages = ['Kannada', 'English', 'Hindi'];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select Chat Language',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...languages.map((lang) {
                  final isSelected = TranslationService.currentLanguage.value.toLowerCase() == lang.toLowerCase();
                  return ListTile(
                    leading: Icon(
                      isSelected ? Icons.check_circle : Icons.circle_outlined,
                      color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
                    ),
                    title: Text(lang == 'Kannada' ? 'ಕನ್ನಡ (Kannada)' : lang == 'Hindi' ? 'हिंदी (Hindi)' : 'English'),
                    onTap: () async {
                      await TranslationService.changeLanguage(lang);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) setState(() {});
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('${TranslationService.translate('language_changed')} $lang')),
                        );
                      }
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  String _cleanText(String text) {
    return text
        .replaceAll(RegExp(r'\*\*'), '')
        .replaceAll(RegExp(r'###'), '')
        .replaceAll(RegExp(r'##'), '')
        .replaceAll(RegExp(r'#'), '')
        .replaceAll(RegExp(r'_'), '')
        .replaceAll(RegExp(r'~'), '')
        .replaceAll(RegExp(r'\*'), '')
        .trim();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: Colors.transparent,
              child: ClipOval(
                child: Image.asset(
                  'assets/images/raitha_bandhu_icon.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Raitha Bandhu',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Colors.greenAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Online • AI Agronomist',
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.language),
            tooltip: 'Language (${_getLanguageDisplay()})',
            onPressed: _showLanguageSelector,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear Chat',
            onPressed: _clearChatHistory,
          ),
        ],
      ),
      body: Column(
        children: [
          // Language Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            color: isDark ? Colors.grey.shade900 : Colors.green.shade50,
            child: Row(
              children: [
                Icon(Icons.mic, size: 16, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Voice language: ${_getLanguageDisplay()} • Tap mic to speak',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.green.shade200 : Colors.green.shade900,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _showLanguageSelector,
                  child: Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return _buildMessageBubble(message, isDark);
              },
            ),
          ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Raitha Bandhu is thinking...',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          // Active Speech Listening Bar
          if (_isListening)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red.shade300, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '🎙️ Listening in ${_getLanguageDisplay()}...',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Speak clearly into microphone / ಮಾತನಾಡಿ...',
                          style: TextStyle(fontSize: 11, color: Colors.red.shade700),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.stop_circle, color: Colors.red, size: 28),
                    tooltip: 'Stop Listening',
                    onPressed: _toggleListening,
                  ),
                ],
              ),
            ),
          _buildMessageInput(isDark),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.transparent,
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/raitha_bandhu_icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75,
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: message.isUser 
                    ? Theme.of(context).primaryColor
                    : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: message.isUser ? const Radius.circular(16) : const Radius.circular(4),
                  bottomRight: message.isUser ? const Radius.circular(4) : const Radius.circular(16),
                ),
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  color: message.isUser 
                      ? Colors.white 
                      : Theme.of(context).textTheme.bodyLarge?.color,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ),
          ),
          if (message.isUser)
            const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildMessageInput(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Theme.of(context).colorScheme.surface : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -2),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: TranslationService.translate('ask_question'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 6),
            // Microphone Voice Recognition Button
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                color: _isListening 
                    ? Colors.red.shade600 
                    : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                shape: BoxShape.circle,
                boxShadow: _isListening
                    ? [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.4),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: IconButton(
                icon: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: _isListening ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                  size: 22,
                ),
                tooltip: _isListening ? 'Stop listening' : 'Voice Input (${_getLanguageDisplay()})',
                onPressed: _toggleListening,
              ),
            ),
            const SizedBox(width: 6),
            // Send Button
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                tooltip: 'Send Message',
                onPressed: _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
