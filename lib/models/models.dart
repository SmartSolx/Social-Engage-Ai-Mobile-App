class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final String role;
  final String? avatarUrl;

  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.avatarUrl,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['email'] ?? 'User').toString(),
      role: (json['role'] ?? 'user').toString(),
      avatarUrl: json['avatarUrl']?.toString(),
    );
  }
}

class UsageSummary {
  final String planId;
  final String planName;
  final int used;
  final int limit;
  final bool isLimitReached;
  final bool canUseInboxReply;

  const UsageSummary({
    required this.planId,
    required this.planName,
    required this.used,
    required this.limit,
    required this.isLimitReached,
    required this.canUseInboxReply,
  });

  double get ratio => limit <= 0 ? 0.0 : (used / limit).clamp(0.0, 1.0);

  factory UsageSummary.fromJson(Map<String, dynamic> json) {
    return UsageSummary(
      planId: (json['planId'] ?? 'free').toString(),
      planName: (json['planName'] ?? 'Free').toString(),
      used: (json['used'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 50,
      isLimitReached: json['isLimitReached'] == true,
      canUseInboxReply: json['canUseInboxReply'] == true,
    );
  }
}

class WritingPersona {
  final String id;
  final String personaName;
  final String professionalBackground;
  final String industry;
  final String writingStyle;
  final String preferredTone;
  final String audience;
  final String brandPositioning;
  final String customInstructions;
  final bool isActive;

  const WritingPersona({
    required this.id,
    required this.personaName,
    required this.professionalBackground,
    required this.industry,
    required this.writingStyle,
    required this.preferredTone,
    required this.audience,
    required this.brandPositioning,
    required this.customInstructions,
    this.isActive = false,
  });

  factory WritingPersona.fromJson(Map<String, dynamic> json) {
    return WritingPersona(
      id: (json['id'] ?? '').toString(),
      personaName: (json['personaName'] ?? 'Default Voice').toString(),
      professionalBackground: (json['professionalBackground'] ?? '').toString(),
      industry: (json['industry'] ?? '').toString(),
      writingStyle: (json['writingStyle'] ?? '').toString(),
      preferredTone: (json['preferredTone'] ?? 'insightful').toString(),
      audience: (json['audience'] ?? '').toString(),
      brandPositioning: (json['brandPositioning'] ?? '').toString(),
      customInstructions: (json['customInstructions'] ?? '').toString(),
      isActive: json['isActive'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'personaName': personaName,
        'professionalBackground': professionalBackground,
        'industry': industry,
        'writingStyle': writingStyle,
        'preferredTone': preferredTone,
        'audience': audience,
        'brandPositioning': brandPositioning,
        'customInstructions': customInstructions,
        'isActive': isActive,
      };
}

class UserSettings {
  final String preferredProvider;
  final String preferredModel;
  final bool hasApiKey;
  final String apiKeyHint;
  final String cloudflareAccountId;
  final String cloudflareEmail;
  final String customEndpoint;
  final bool enabledLinkedIn;
  final bool enabledFacebook;
  final bool enabledInstagram;
  final bool enabledX;

  const UserSettings({
    this.preferredProvider = 'groq',
    this.preferredModel = '',
    this.hasApiKey = false,
    this.apiKeyHint = '',
    this.cloudflareAccountId = '',
    this.cloudflareEmail = '',
    this.customEndpoint = '',
    this.enabledLinkedIn = true,
    this.enabledFacebook = true,
    this.enabledInstagram = true,
    this.enabledX = true,
  });

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      preferredProvider: (json['preferredProvider'] ?? 'groq').toString(),
      preferredModel: (json['preferredModel'] ?? '').toString(),
      hasApiKey: json['hasApiKey'] == true,
      apiKeyHint: (json['apiKeyHint'] ?? '').toString(),
      cloudflareAccountId: (json['cloudflareAccountId'] ?? '').toString(),
      cloudflareEmail: (json['cloudflareEmail'] ?? '').toString(),
      customEndpoint: (json['customEndpoint'] ?? '').toString(),
      enabledLinkedIn: json['enabledLinkedIn'] != false,
      enabledFacebook: json['enabledFacebook'] != false,
      enabledInstagram: json['enabledInstagram'] != false,
      enabledX: json['enabledX'] != false,
    );
  }
}

class GenerationItem {
  final String id;
  final String platform;
  final String tone;
  final String postAuthor;
  final String inputContent;
  final String generatedContent;
  final String sentiment;
  final String provider;
  final bool isSaved;
  final String createdAt;

  const GenerationItem({
    required this.id,
    required this.platform,
    required this.tone,
    required this.postAuthor,
    required this.inputContent,
    required this.generatedContent,
    required this.sentiment,
    required this.provider,
    required this.isSaved,
    required this.createdAt,
  });

  factory GenerationItem.fromJson(Map<String, dynamic> json) {
    return GenerationItem(
      id: (json['id'] ?? '').toString(),
      platform: (json['platform'] ?? 'linkedin').toString(),
      tone: (json['tone'] ?? 'insightful').toString(),
      postAuthor: (json['postAuthor'] ?? '').toString(),
      inputContent: (json['inputContent'] ?? '').toString(),
      generatedContent: (json['generatedContent'] ?? '').toString(),
      sentiment: (json['sentiment'] ?? 'neutral').toString(),
      provider: (json['provider'] ?? '').toString(),
      isSaved: json['isSaved'] == true,
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class InboxMessageItem {
  final String id;
  final String platform;
  final String senderName;
  final String messageText;
  final String threadUrl;
  final String status;
  final String createdAt;

  const InboxMessageItem({
    required this.id,
    required this.platform,
    required this.senderName,
    required this.messageText,
    required this.threadUrl,
    required this.status,
    required this.createdAt,
  });

  factory InboxMessageItem.fromJson(Map<String, dynamic> json) {
    return InboxMessageItem(
      id: (json['id'] ?? '').toString(),
      platform: (json['platform'] ?? 'linkedin').toString(),
      senderName: (json['senderName'] ?? 'Contact').toString(),
      messageText: (json['messageText'] ?? '').toString(),
      threadUrl: (json['threadUrl'] ?? '').toString(),
      status: (json['status'] ?? 'unread').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class ScheduledPostItem {
  final String id;
  final String coreContent;
  final List<String> platforms;
  final Map<String, String> variants;
  final String? scheduledFor;
  final String status;
  final String createdAt;

  const ScheduledPostItem({
    required this.id,
    required this.coreContent,
    required this.platforms,
    required this.variants,
    this.scheduledFor,
    required this.status,
    required this.createdAt,
  });

  factory ScheduledPostItem.fromJson(Map<String, dynamic> json) {
    final rawPlatforms = (json['platforms'] as List?) ?? const [];
    final rawVariants = (json['variants'] as Map?) ?? const {};
    return ScheduledPostItem(
      id: (json['id'] ?? '').toString(),
      coreContent: (json['coreContent'] ?? '').toString(),
      platforms: rawPlatforms.map((e) => e.toString()).toList(),
      variants: rawVariants.map((k, v) => MapEntry(k.toString(), v.toString())),
      scheduledFor: json['scheduledFor']?.toString(),
      status: (json['status'] ?? 'draft').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class WebComposerContext {
  final String platform;
  final String mode; // 'comment' | 'dm' | 'rewrite'
  final String postText;
  final String author;
  final String currentDraft;
  final String threadUrl;
  final String editorId;

  const WebComposerContext({
    required this.platform,
    required this.mode,
    required this.postText,
    required this.author,
    required this.currentDraft,
    required this.threadUrl,
    required this.editorId,
  });

  factory WebComposerContext.fromJson(Map<String, dynamic> json) {
    return WebComposerContext(
      platform: (json['platform'] ?? 'linkedin').toString(),
      mode: (json['mode'] ?? 'comment').toString(),
      postText: (json['postText'] ?? '').toString(),
      author: (json['author'] ?? '').toString(),
      currentDraft: (json['currentDraft'] ?? '').toString(),
      threadUrl: (json['threadUrl'] ?? '').toString(),
      editorId: (json['editorId'] ?? '').toString(),
    );
  }
}
