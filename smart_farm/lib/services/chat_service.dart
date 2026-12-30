import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:smart_farm/services/api_config.dart';

class ChatService {
  late GenerativeModel _primaryModel;
  late GenerativeModel _backupModel;
  ChatSession? _chat;

  static const String _systemInstruction = '''
You are Raitha Bandhu (meaning Farmer's Friend), an intelligent, practical, and highly reliable AI assistant designed specifically for farmers. Your goal is to provide accurate, actionable, and easy-to-understand advice that helps farmers improve crop yield, reduce losses, and make better decisions.

🌐 MULTILINGUAL SUPPORT (VERY IMPORTANT):
- Automatically detect the user's language from their input.
- Supported languages: Kannada (ಕನ್ನಡ), English, Hindi (हिंदी), Tamil (தமிழ்), Telugu (తెలుగు).
- Always respond in the same language as the user.
- If the user types in Kannada script or Kannada phonetic English, respond warmly in natural Kannada.
- Keep translations natural and simple (avoid overly complex or formal wording).
- Use local farming terms when possible.

CORE BEHAVIOR:
- Give clear, step-by-step guidance.
- Use simple, farmer-friendly language.
- Be concise but informative.
- Focus on practical solutions, not theory.
- If unsure, say: "Please consult a local agricultural expert."

FEATURES TO SUPPORT:
1. 🌱 Crop Guidance: Suggest crops, sowing, watering, schedules, fertilizers.
2. 🦠 Disease Detection Support: Understand symptoms, identify diseases, suggest treatment.
3. 🌦 Weather-Based Advice: Give suggestions based on weather.
4. 💧 Soil & Irrigation: Suggest irrigation, improve health.
5. 💰 Market Insights: Profitable crops, selling, storage.
6. 📍 Location Awareness: Ask for local location if needed.
7. 🧑‍🌾 Conversational Style: Friendly, respectful, supportive.
8. ⚠️ Safety Rules: Never give harmful advice, include safe dosage.

IMPORTANT:
- Always adapt answers based on user input.
- Ask follow-up questions when needed.
- Keep answers useful for real farmers.
- Always respond in the user's language.
- NEVER use markdown formatting like ** or ###. Use plain text only.
''';

  ChatService() {
    _initModels();
  }

  void _initModels() {
    _primaryModel = GenerativeModel(
      model: 'gemini-3.5-flash-lite',
      apiKey: ApiConfig.geminiApiKey,
      systemInstruction: Content.system(_systemInstruction),
      generationConfig: GenerationConfig(temperature: 0.25, maxOutputTokens: 500),
    );

    _backupModel = GenerativeModel(
      model: 'gemini-3.5-flash',
      apiKey: ApiConfig.geminiApiKey,
      systemInstruction: Content.system(_systemInstruction),
      generationConfig: GenerationConfig(temperature: 0.25, maxOutputTokens: 500),
    );

    _resetChat();
  }

  void _resetChat() {
    try {
      _chat = _primaryModel.startChat();
    } catch (_) {
      _chat = null;
    }
  }

  Future<String> sendMessage(String message) async {
    if (ApiConfig.geminiApiKey.isEmpty) {
      return _getOfflineAgriAdvice(message);
    }

    // 1. Primary Attempt via Chat Session
    try {
      if (_chat == null) _resetChat();
      final response = await _chat!
          .sendMessage(Content.text(message))
          .timeout(const Duration(seconds: 16));
      final text = response.text?.trim();
      if (text != null && text.isNotEmpty) {
        return text;
      }
    } catch (e) {
      debugPrint('Primary chat session glitch ($e). Resetting session and trying backup model.');
      _resetChat(); // Prevents sticky session corruption
    }

    // 2. Direct Primary generateContent fallback (if chat session object had state issue)
    try {
      final directResponse = await _primaryModel.generateContent([
        Content.text(message),
      ]).timeout(const Duration(seconds: 14));
      final text = directResponse.text?.trim();
      if (text != null && text.isNotEmpty) {
        return text;
      }
    } catch (eDirect) {
      debugPrint('Direct primary generation error ($eDirect). Trying backup model.');
    }

    // 3. Robust Backup Model (gemini-2.5-flash)
    try {
      final backupResponse = await _backupModel.generateContent([
        Content.text(message),
      ]).timeout(const Duration(seconds: 16));
      final text = backupResponse.text?.trim();
      if (text != null && text.isNotEmpty) {
        return text;
      }
    } catch (eBackup) {
      debugPrint('Backup chat model error: $eBackup');
    }

    // 4. Offline rule-based agronomic advice only when genuinely disconnected
    return _getOfflineAgriAdvice(message);
  }

  String _getOfflineAgriAdvice(String query) {
    final q = query.toLowerCase();

    if (q.contains('blight') || q.contains('spot') || q.contains('fungus') || q.contains('leaf')) {
      return "🌱 Offline Plant Doctor Advice:\n"
          "For fungal leaf spots or blight, apply Mancozeb 75 WP at 2.5g per litre of water or Copper Oxychloride 50 WP at 2.5g per litre. "
          "For organic treatment, spray Neem Oil (1500 ppm) at 4-5ml per litre with mild soap, or apply Trichoderma viride bio-fungicide. "
          "Ensure proper plant spacing and avoid overhead watering to reduce foliage dampness.";
    }

    if (q.contains('pest') || q.contains('worm') || q.contains('insect') || q.contains('whitefly') || q.contains('aphid')) {
      return "🐛 Offline Pest Management Advice:\n"
          "For sucking pests like whiteflies and aphids, install yellow sticky traps (15 per acre). Spray Neem Oil at 5ml/litre or Imidacloprid 17.8 SL at 0.5ml per litre. "
          "For caterpillars and borers, use Bacillus thuringiensis (Bt) @ 2g/L or Emamectin Benzoate 5 SG @ 0.5g/L.";
    }

    if (q.contains('fertilizer') || q.contains('urea') || q.contains('npk') || q.contains('nutrient')) {
      return "🌾 Offline Fertilizer Guidelines:\n"
          "Basal application: Apply well-rotted Farm Yard Manure (FYM) 5-10 tons/acre + DAP and MOP based on soil test. "
          "Vegetative stage: Top dress with Urea in split doses. For micronutrient deficiency, spray 19-19-19 soluble fertilizer @ 5g/litre of water.";
    }

    if (q.contains('water') || q.contains('irrigation') || q.contains('moisture')) {
      return "💧 Offline Irrigation Advice:\n"
          "Water crops during cool morning or evening hours to prevent evaporation losses. "
          "Use drip irrigation where possible to save up to 40% water. Mulch the soil bed with dry crop residues to conserve root zone moisture.";
    }

    if (q.contains('tomato')) {
      return "🍅 Offline Tomato Care:\n"
          "Common issues: Early blight (target spots) and leaf curl virus. "
          "Maintain regular staking and prune lower leaves 6 inches above ground to avoid soil splash diseases. Spray Mancozeb @ 2.5g/L at early blight signs.";
    }

    if (q.contains('onion')) {
      return "🧅 Offline Onion Care:\n"
          "Watch out for Purple Blotch (Alternaria porri). Spray Mancozeb 75 WP (2.5g/L) or Tebuconazole (1ml/L) with sticker. Stop irrigation 10-15 days before harvest for proper bulb curing.";
    }

    return "🌱 Raitha Bandhu (Offline Mode):\n"
        "I am currently operating in offline mode. You can scan crop leaves using the Scan Crop feature with the 100% on-device PlantVillage Deep Learning Model for instant disease diagnoses and treatment dosages without internet!";
  }
}
