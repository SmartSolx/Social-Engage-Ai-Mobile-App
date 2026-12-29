class AppConfig {
  static const String appName = 'Social Engage AI';
  static const String appVersion = '1.0.0';
  static const String defaultBaseUrl = 'https://engage.smartsolx.com';
  static const String supportEmail = 'engage@smartsolx.com';
  static const String privacyPolicyUrl = 'https://engage.smartsolx.com/privacy';
  static const String termsUrl = 'https://engage.smartsolx.com/terms';
  static const String apkDownloadUrl = 'https://engage.smartsolx.com/downloads/social-engage-ai.apk';

  static const List<SocialPlatformInfo> platforms = [
    SocialPlatformInfo(
      id: 'linkedin',
      name: 'LinkedIn',
      shortName: 'in',
      mobileUrl: 'https://www.linkedin.com/feed/',
      messagesUrl: 'https://www.linkedin.com/messaging/',
      brandColorHex: 0xFF0A66C2,
    ),
    SocialPlatformInfo(
      id: 'facebook',
      name: 'Facebook',
      shortName: 'fb',
      mobileUrl: 'https://m.facebook.com/',
      messagesUrl: 'https://m.facebook.com/messages/',
      brandColorHex: 0xFF1877F2,
    ),
    SocialPlatformInfo(
      id: 'instagram',
      name: 'Instagram',
      shortName: 'ig',
      mobileUrl: 'https://www.instagram.com/',
      messagesUrl: 'https://www.instagram.com/direct/inbox/',
      brandColorHex: 0xFFE4405F,
    ),
    SocialPlatformInfo(
      id: 'x',
      name: 'X (Twitter)',
      shortName: 'X',
      mobileUrl: 'https://x.com/home',
      messagesUrl: 'https://x.com/messages',
      brandColorHex: 0xFF111827,
    ),
  ];

  static const List<ToneOption> commentTones = [
    ToneOption(
      id: 'insightful',
      label: 'Insightful',
      emoji: '💡',
      hint: 'Sharp takeaway or second-order angle',
    ),
    ToneOption(
      id: 'question',
      label: 'Question',
      emoji: '❓',
      hint: 'Specific curiosity that invites a reply',
    ),
    ToneOption(
      id: 'supportive',
      label: 'Supportive',
      emoji: '🙌',
      hint: 'Warm validation tied to a real detail',
    ),
    ToneOption(
      id: 'story',
      label: 'Relatable',
      emoji: '🔗',
      hint: 'Connects to a real-world pattern',
    ),
    ToneOption(
      id: 'punchy',
      label: 'Punchy',
      emoji: '⚡',
      hint: 'Short, witty, memorable 1–2 liner',
    ),
    ToneOption(
      id: 'smart_polish',
      label: 'Smart Polish',
      emoji: '✨',
      hint: 'Fix grammar & rewrite smartly',
    ),
  ];

  static const List<ToneOption> inboxTones = [
    ToneOption(
      id: 'professional',
      label: 'Professional',
      emoji: '💼',
      hint: 'Clear, polished business reply',
    ),
    ToneOption(
      id: 'friendly',
      label: 'Friendly',
      emoji: '👋',
      hint: 'Warm and approachable',
    ),
    ToneOption(
      id: 'concise',
      label: 'Concise',
      emoji: '⚡',
      hint: 'Short, direct 1–2 liner',
    ),
    ToneOption(
      id: 'follow_up',
      label: 'Follow-Up',
      emoji: '📌',
      hint: 'Move the conversation forward',
    ),
    ToneOption(
      id: 'decline',
      label: 'Polite Decline',
      emoji: '🙏',
      hint: 'Graciously pass on an offer',
    ),
    ToneOption(
      id: 'smart_polish',
      label: 'Smart Polish',
      emoji: '✨',
      hint: 'Fix grammar & rewrite smartly',
    ),
  ];
}

class SocialPlatformInfo {
  final String id;
  final String name;
  final String shortName;
  final String mobileUrl;
  final String messagesUrl;
  final int brandColorHex;

  const SocialPlatformInfo({
    required this.id,
    required this.name,
    required this.shortName,
    required this.mobileUrl,
    required this.messagesUrl,
    required this.brandColorHex,
  });
}

class ToneOption {
  final String id;
  final String label;
  final String emoji;
  final String hint;

  const ToneOption({
    required this.id,
    required this.label,
    required this.emoji,
    required this.hint,
  });
}
