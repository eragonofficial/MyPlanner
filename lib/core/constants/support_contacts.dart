import 'package:url_launcher/url_launcher.dart';

/// Centralized official contact details and cross-platform launchers for
/// Telegram support, Email support, and Phone support across Web and Android.
class SupportContacts {
  SupportContacts._();

  static const String telegramHandle = '@eragon_english';
  static const String telegramUrl = 'https://t.me/eragon_english';

  static const String emailAddress = 'eragonofficial070@gmail.com';
  static const String emailUri = 'mailto:eragonofficial070@gmail.com';

  static const String phoneDisplay = '+998-77-114-25-06';
  static const String phoneDialNumber = '+998771142506';
  static const String phoneUri = 'tel:+998771142506';

  static Future<void> openTelegram() => _launchExternalUri(telegramUrl);

  static Future<void> openEmail() => _launchExternalUri(emailUri);

  static Future<void> openPhone() => _launchExternalUri(phoneUri);

  static Future<void> _launchExternalUri(String rawUri) async {
    final uri = Uri.parse(rawUri);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
    } catch (_) {
      // Fallback cleanly to platformDefault below.
    }

    try {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      // Ignore launcher unavailability on unsupported platforms cleanly.
    }
  }
}
