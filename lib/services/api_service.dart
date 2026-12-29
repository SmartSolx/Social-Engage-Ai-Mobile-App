import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final String? code;

  ApiException(this.message, {this.statusCode = 0, this.code});

  @override
  String toString() => message;
}

class ApiService {
  String baseUrl;
  String? accessToken;

  ApiService({
    this.baseUrl = AppConfig.defaultBaseUrl,
    this.accessToken,
  });

  Uri _uri(String path, [Map<String, String>? query]) {
    final cleanBase = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$cleanBase/api$cleanPath');
    return query != null ? uri.replace(queryParameters: query) : uri;
  }

  Map<String, String> _headers() {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (accessToken != null && accessToken!.isNotEmpty) {
      h['Authorization'] = 'Bearer $accessToken';
    }
    return h;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final uri = _uri(path, query);
    http.Response res;
    try {
      switch (method) {
        case 'GET':
          res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 45));
          break;
        case 'POST':
          res = await http
              .post(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 60));
          break;
        case 'PUT':
          res = await http
              .put(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 45));
          break;
        case 'PATCH':
          res = await http
              .patch(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 45));
          break;
        case 'DELETE':
          res = await http.delete(uri, headers: _headers()).timeout(const Duration(seconds: 45));
          break;
        default:
          throw ApiException('Unsupported HTTP method: $method');
      }
    } on SocketException {
      throw ApiException('No internet connection. Please check your network.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error: $e');
    }

    Map<String, dynamic> decoded;
    try {
      decoded = (jsonDecode(res.body) as Map).cast<String, dynamic>();
    } catch (_) {
      throw ApiException(
        'Unexpected server response (HTTP ${res.statusCode}).',
        statusCode: res.statusCode,
      );
    }

    if (res.statusCode >= 400 || decoded['ok'] == false) {
      throw ApiException(
        (decoded['error'] ?? decoded['message'] ?? 'Request failed (HTTP ${res.statusCode}).').toString(),
        statusCode: res.statusCode,
        code: decoded['code']?.toString(),
      );
    }
    return decoded;
  }

  // ---- Auth ----

  Future<Map<String, dynamic>> requestEmailOtp({
    required String email,
    required String password,
    String purpose = 'login',
    String? fullName,
  }) {
    return _request('POST', '/auth/email/request-otp', body: {
      'email': email.trim(),
      'password': password,
      'purpose': purpose,
      if (fullName != null && fullName.trim().isNotEmpty) 'fullName': fullName.trim(),
    });
  }

  Future<Map<String, dynamic>> verifyEmailOtp({
    required String email,
    required String code,
    required String deviceIdentifier,
    String purpose = 'login',
    String deviceName = 'Social Engage Mobile App',
  }) {
    return _request('POST', '/auth/email/verify-otp', body: {
      'email': email.trim(),
      'code': code.trim(),
      'purpose': purpose,
      'client': 'mobile',
      'deviceName': deviceName,
      'deviceIdentifier': deviceIdentifier,
    });
  }

  Future<Map<String, dynamic>> startDevicePairing({
    required String deviceIdentifier,
    String deviceName = 'Social Engage Mobile App',
  }) {
    return _request('POST', '/extension/pair', body: {
      'deviceName': deviceName,
      'deviceIdentifier': deviceIdentifier,
    });
  }

  Future<Map<String, dynamic>> pollDevicePairing(String code) {
    return _request('GET', '/extension/pair', query: {'code': code});
  }

  Future<Map<String, dynamic>> getMe() => _request('GET', '/auth/me');

  // ---- AI Generation (Comment, DM Reply, Rewrite) ----

  Future<Map<String, dynamic>> generateComment({
    required String platform,
    required String tone,
    required String postText,
    String postAuthor = '',
    String replyToText = '',
    String replyToAuthor = '',
  }) {
    return _request('POST', '/ai/generate', body: {
      'platform': platform,
      'tone': tone,
      'postText': postText,
      'postAuthor': postAuthor,
      if (replyToText.isNotEmpty) 'replyToText': replyToText,
      if (replyToAuthor.isNotEmpty) 'replyToAuthor': replyToAuthor,
    });
  }

  Future<Map<String, dynamic>> generateInboxReply({
    required String platform,
    required String tone,
    required String incomingMessage,
    String senderName = '',
    String contextNotes = '',
  }) {
    return _request('POST', '/ai/inbox-reply', body: {
      'platform': platform,
      'tone': tone,
      'incomingMessage': incomingMessage,
      'senderName': senderName,
      if (contextNotes.isNotEmpty) 'contextNotes': contextNotes,
    });
  }

  Future<Map<String, dynamic>> rewriteText({
    required String platform,
    required String draftText,
    String tone = 'smart_polish',
    String contextNotes = '',
  }) {
    return _request('POST', '/extension/rewrite', body: {
      'platform': platform,
      'tone': tone,
      'draftText': draftText,
      if (contextNotes.isNotEmpty) 'contextNotes': contextNotes,
    });
  }

  // ---- Generations & Usage ----

  Future<List<GenerationItem>> listGenerations({int limit = 30}) async {
    final data = await _request('GET', '/generations', query: {'limit': '$limit'});
    final list = (data['generations'] as List?) ?? const [];
    return list
        .map((e) => GenerationItem.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<void> toggleGenerationSaved(String id, bool isSaved) async {
    await _request('PATCH', '/generations/$id', body: {'isSaved': isSaved});
  }

  // ---- Post Studio ----

  Future<List<String>> optimizeHooks({
    required String idea,
    String keywords = '',
    String targetAudience = '',
  }) async {
    final data = await _request('POST', '/post-studio/optimize-hooks', body: {
      'coreContent': idea,
      if (keywords.isNotEmpty) 'keywords': keywords,
      if (targetAudience.isNotEmpty) 'targetAudience': targetAudience,
    });
    final hooks = (data['hooks'] as List?) ?? const [];
    return hooks.map((e) => e.toString()).toList();
  }

  Future<Map<String, dynamic>> repurposePost({
    required String coreContent,
    required List<String> platforms,
    String generationMode = 'repurpose',
    String keywords = '',
    String goal = '',
    String targetAudience = '',
  }) {
    return _request('POST', '/post-studio/repurpose', body: {
      'generationMode': generationMode,
      'coreContent': coreContent,
      'platforms': platforms,
      if (keywords.isNotEmpty) 'keywords': keywords,
      if (goal.isNotEmpty) 'goal': goal,
      if (targetAudience.isNotEmpty) 'targetAudience': targetAudience,
    });
  }

  Future<List<ScheduledPostItem>> listScheduledPosts() async {
    final data = await _request('GET', '/post-studio/posts');
    final list = (data['posts'] as List?) ?? const [];
    return list
        .map((e) => ScheduledPostItem.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<ScheduledPostItem> createPost({
    required String action, // 'publish_now' | 'schedule' | 'draft'
    required String coreContent,
    required List<String> platforms,
    required Map<String, String> variants,
    String? scheduledFor,
  }) async {
    final data = await _request('POST', '/post-studio/posts', body: {
      'action': action,
      'coreContent': coreContent,
      'platforms': platforms,
      'variants': variants,
      if (scheduledFor != null) 'scheduledFor': scheduledFor,
    });
    return ScheduledPostItem.fromJson((data['post'] as Map).cast<String, dynamic>());
  }

  Future<void> deletePost(String id) async {
    await _request('DELETE', '/post-studio/posts/$id');
  }

  // ---- Personas ----

  Future<Map<String, dynamic>> getPersonas() => _request('GET', '/persona');

  Future<Map<String, dynamic>> savePersona(WritingPersona persona, {bool isNew = false}) {
    return _request(isNew ? 'POST' : 'PUT', '/persona', body: persona.toJson());
  }

  Future<void> deletePersona(String id) async {
    await _request('DELETE', '/persona', query: {'id': id});
  }

  // ---- Inbox Queue ----

  Future<List<InboxMessageItem>> listInboxMessages() async {
    final data = await _request('GET', '/inbox/messages');
    final list = (data['messages'] as List?) ?? const [];
    return list
        .map((e) => InboxMessageItem.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<void> syncInboxMessage({
    required String platform,
    required String senderName,
    required String messageText,
    String threadUrl = '',
  }) async {
    await _request('POST', '/inbox/messages', body: {
      'platform': platform,
      'senderName': senderName,
      'messageText': messageText,
      if (threadUrl.isNotEmpty) 'threadUrl': threadUrl,
    });
  }

  Future<void> updateInboxStatus(String id, String status) async {
    await _request('PATCH', '/inbox/messages/$id', body: {'status': status});
  }

  Future<void> deleteInboxMessage(String id) async {
    await _request('DELETE', '/inbox/messages/$id');
  }

  // ---- Settings ----

  Future<UserSettings> getSettings() async {
    final data = await _request('GET', '/settings');
    return UserSettings.fromJson((data['settings'] as Map).cast<String, dynamic>());
  }

  Future<UserSettings> updateSettings(Map<String, dynamic> patch) async {
    final data = await _request('PUT', '/settings', body: patch);
    return UserSettings.fromJson((data['settings'] as Map).cast<String, dynamic>());
  }

  Future<Map<String, dynamic>> testAiConnection() =>
      _request('POST', '/settings/test-ai');
}
