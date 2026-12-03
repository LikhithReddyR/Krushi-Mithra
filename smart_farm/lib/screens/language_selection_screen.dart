import 'package:flutter/material.dart';
import 'package:smart_farm/main.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/theme/app_theme.dart';

class LanguageSelectionScreen extends StatefulWidget {
  final bool isStandalone;
  const LanguageSelectionScreen({super.key, this.isStandalone = false});

  static void showLanguageBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final languages = const [
      {'name': 'English', 'native': 'English', 'flag': '🌐'},
      {'name': 'ಕನ್ನಡ', 'native': 'ಕನ್ನಡ (Kannada)', 'flag': '🌾'},
      {'name': 'हिंदी', 'native': 'हिंदी (Hindi)', 'flag': '🇮🇳'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ValueListenableBuilder<String>(
        valueListenable: TranslationService.currentLanguage,
        builder: (context, activeLang, _) {
          return Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.translate, color: Theme.of(context).primaryColor, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      TranslationService.translate('change_language'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  TranslationService.translate('choose_language_desc'),
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ...languages.map((item) {
                  final langName = item['name']!;
                  final isSelected = TranslationService.normalizeLanguage(activeLang) ==
                      TranslationService.normalizeLanguage(langName);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        await TranslationService.changeLanguage(langName);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFF1E293B),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              duration: const Duration(seconds: 2),
                              content: Row(
                                children: [
                                  const Icon(Icons.check_circle, color: Color(0xFF22C55E), size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${TranslationService.translate('language_changed')} $langName',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(context).primaryColor.withValues(alpha: isDark ? 0.25 : 0.12)
                              : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? Theme.of(context).primaryColor
                                : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(item['flag']!, style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                item['native']!,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected
                                      ? Theme.of(context).primaryColor
                                      : textColor,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(Icons.check_circle, color: Theme.of(context).primaryColor, size: 22)
                            else
                              Icon(Icons.circle_outlined, color: Colors.grey.shade400, size: 22),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  State<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  final List<String> _languages = ['English', 'हिंदी', 'ಕನ್ನಡ'];

  void _onLanguageSelected(String lang) {
    TranslationService.changeLanguage(lang);
  }

  void _continue() async {
    await TranslationService.changeLanguage(TranslationService.currentLanguage.value);
    if (!mounted) return;
    if (widget.isStandalone) {
      Navigator.pop(context);
    } else {
      // Go to MainScreen after onboarding/login is complete
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
        (route) => false,
      );
    }
  }

  // ...existing code...

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F2EA), // Match login theme
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              Image.asset('assets/images/logo.png', width: 80, height: 80),
              const SizedBox(height: 24),
              ValueListenableBuilder<String>(
                valueListenable: TranslationService.currentLanguage,
                builder: (context, currentLang, _) {
                  String title = 'Choose Your Language';
                  String subtitle = 'Select a language to use throughout the app.';
                  String btnText = 'Continue';

                  if (currentLang == 'हिंदी') {
                    title = 'अपनी भाषा चुनें';
                    subtitle = 'ऐप में उपयोग करने के लिए एक भाषा चुनें।';
                    btnText = 'जारी रखें';
                  } else if (currentLang == 'ಕನ್ನಡ') {
                    title = 'ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ';
                    subtitle = 'ಅಪ್ಲಿಕೇಶನ್‌ನಾದ್ಯಂತ ಬಳಸಲು ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ.';
                    btnText = 'ಮುಂದುವರಿಸಿ';
                  }

                  return Column(
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3D3D3D),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 16,
                          height: 1.4,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 48),
              Expanded(
                child: ListView.separated(
                  itemCount: _languages.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final lang = _languages[index];
                    return ValueListenableBuilder<String>(
                      valueListenable: TranslationService.currentLanguage,
                      builder: (context, currentLang, _) {
                        final isSelected = currentLang == lang;
                        return GestureDetector(
                          onTap: () => _onLanguageSelected(lang),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.primaryColor : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? AppTheme.primaryColor : Colors.grey.withOpacity(0.3),
                                width: 2,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppTheme.primaryColor.withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  lang,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    color: isSelected ? Colors.white : Colors.black87,
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(Icons.check_circle, color: Colors.white, size: 24)
                                else
                                  const Icon(Icons.radio_button_unchecked, color: Colors.grey, size: 24),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              ValueListenableBuilder<String>(
                valueListenable: TranslationService.currentLanguage,
                builder: (context, currentLang, _) {
                  String btnText = 'Continue';
                  if (currentLang == 'हिंदी') btnText = 'जारी रखें';
                  if (currentLang == 'ಕನ್ನಡ') btnText = 'ಮುಂದುವರಿಸಿ';

                  return SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _continue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: Text(
                        btnText,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
