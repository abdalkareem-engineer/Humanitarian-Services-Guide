import 'package:flutter/material.dart';
import '../app_locale.dart';

/// A small pill button that flips the app's language between Arabic
/// and English. Always shows the language it would switch *to* (not
/// the current one) — e.g. while the app is in Arabic, it shows "EN".
/// This matches the common convention used by most apps' language
/// switchers and avoids the user having to read their current
/// language to figure out what tapping the button does.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocaleNotifier,
      builder: (context, locale, _) {
        final isArabic = locale.languageCode == 'ar';
        return Material(
          color: Colors.white,
          shape: const StadiumBorder(
            side: BorderSide(color: Color(0xFFE0E0E0)),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              appLocaleNotifier.value = isArabic
                  ? const Locale('en')
                  : const Locale('ar');
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.language,
                    size: 16,
                    color: Color(0xFF1565C0),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isArabic ? 'EN' : 'عربي',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1565C0),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
