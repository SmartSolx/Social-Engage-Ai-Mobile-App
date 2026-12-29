import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class AppState extends ChangeNotifier {
  final StorageService storage;
  final ApiService api;

  bool isInitializing = true;
  bool isAuthenticated = false;
  ThemeMode themeMode = ThemeMode.system;

  UserProfile? user;
  UsageSummary? usage;
  UserSettings settings = const UserSettings();
  WritingPersona? activePersona;
  List<WritingPersona> personas = const [];
  int maxPersonas = 1;
  List<GenerationItem> generations = const [];
  List<InboxMessageItem> inboxMessages = const [];
  List<ScheduledPostItem> scheduledPosts = const [];

  AppState({
    required this.storage,
    required this.api,
  });

  Future<void> initialize() async {
    isInitializing = true;
    notifyListeners();

    api.baseUrl = await storage.getBaseUrl();
    themeMode = await storage.getThemeMode();
    final token = await storage.getAccessToken();

    if (token != null && token.isNotEmpty) {
      api.accessToken = token;
      try {
        await refreshAccount();
        isAuthenticated = true;
      } catch (_) {
        // Token expired or revoked
        api.accessToken = null;
        await storage.clearAccessToken();
        isAuthenticated = false;
      }
    }

    isInitializing = false;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await storage.saveThemeMode(mode);
    notifyListeners();
  }

  Future<void> setBaseUrl(String url) async {
    await storage.saveBaseUrl(url);
    api.baseUrl = await storage.getBaseUrl();
    notifyListeners();
  }

  Future<void> completeLoginWithToken(String token) async {
    api.accessToken = token;
    await storage.saveAccessToken(token);
    await refreshAccount();
    isAuthenticated = true;
    notifyListeners();
  }

  Future<void> logout() async {
    api.accessToken = null;
    await storage.clearAccessToken();
    isAuthenticated = false;
    user = null;
    usage = null;
    personas = const [];
    activePersona = null;
    generations = const [];
    inboxMessages = const [];
    scheduledPosts = const [];
    notifyListeners();
  }

  Future<void> refreshAccount() async {
    final me = await api.getMe();
    user = UserProfile.fromJson((me['user'] as Map).cast<String, dynamic>());
    if (me['usage'] is Map) {
      usage = UsageSummary.fromJson((me['usage'] as Map).cast<String, dynamic>());
    }
    await Future.wait([
      refreshSettings(),
      refreshPersonas(),
      refreshGenerations(),
      refreshScheduledPosts(),
      refreshInboxMessages(),
    ]);
    notifyListeners();
  }

  Future<void> refreshSettings() async {
    try {
      settings = await api.getSettings();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshPersonas() async {
    try {
      final data = await api.getPersonas();
      maxPersonas = (data['maxPersonas'] as num?)?.toInt() ?? 1;
      if (data['persona'] is Map) {
        activePersona = WritingPersona.fromJson((data['persona'] as Map).cast<String, dynamic>());
      }
      final list = (data['personas'] as List?) ?? const [];
      personas = list
          .map((e) => WritingPersona.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshGenerations() async {
    try {
      generations = await api.listGenerations(limit: 30);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshScheduledPosts() async {
    try {
      scheduledPosts = await api.listScheduledPosts();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshInboxMessages() async {
    try {
      inboxMessages = await api.listInboxMessages();
      notifyListeners();
    } catch (_) {
      // Free plan returns 403 for synced inbox queue — gracefully ignore
      inboxMessages = const [];
    }
  }

  void updateUsageFromResponse(dynamic rawUsage) {
    if (rawUsage is Map) {
      usage = UsageSummary.fromJson(rawUsage.cast<String, dynamic>());
      notifyListeners();
    }
  }
}
