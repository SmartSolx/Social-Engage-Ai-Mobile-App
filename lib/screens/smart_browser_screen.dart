import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_assistant_sheet.dart';

class SmartBrowserScreen extends StatefulWidget {
  const SmartBrowserScreen({super.key});

  @override
  State<SmartBrowserScreen> createState() => _SmartBrowserScreenState();
}

class _SmartBrowserScreenState extends State<SmartBrowserScreen> {
  late final WebViewController _controller;
  SocialPlatformInfo _activePlatform = AppConfig.platforms.first;
  bool _isMessagesView = false;
  int _progress = 0;
  String _bridgeScript = '';

  @override
  void initState() {
    super.initState();
    _initBridgeAndWebView();
  }

  Future<void> _initBridgeAndWebView() async {
    _bridgeScript = await rootBundle.loadString('assets/js/social_engage_mobile_bridge.js');

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'SocialEngageBridge',
        onMessageReceived: (JavaScriptMessage message) {
          _handleBridgeMessage(message.message);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageFinished: (_) async {
            await _injectBridge();
          },
        ),
      )
      ..loadRequest(Uri.parse(_activePlatform.mobileUrl));

    if (mounted) setState(() {});
  }

  Future<void> _injectBridge() async {
    if (_bridgeScript.isEmpty) return;
    try {
      await _controller.runJavaScript(_bridgeScript);
    } catch (_) {}
  }

  void _handleBridgeMessage(String raw) {
    try {
      final decoded = (jsonDecode(raw) as Map).cast<String, dynamic>();
      final ctx = WebComposerContext.fromJson(decoded);
      _openAiAssistant(ctx);
    } catch (_) {}
  }

  void _openAiAssistant(WebComposerContext ctx) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AiAssistantSheet(
        composerContext: ctx,
        onInsertText: (text) async {
          final encodedEditorId = jsonEncode(ctx.editorId);
          final encodedText = jsonEncode(text);
          await _controller.runJavaScript(
            'window.__socialEngageInsertText && window.__socialEngageInsertText($encodedEditorId, $encodedText);',
          );
        },
      ),
    );
  }

  void _switchPlatform(SocialPlatformInfo platform, {bool messages = false}) {
    setState(() {
      _activePlatform = platform;
      _isMessagesView = messages;
    });
    _controller.loadRequest(Uri.parse(messages ? platform.messagesUrl : platform.mobileUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: AppConfig.platforms.map((p) {
              final selected = p.id == _activePlatform.id;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(p.name),
                  selected: selected,
                  onSelected: (_) => _switchPlatform(p, messages: false),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          IconButton(
            tooltip: _isMessagesView ? 'Go to Feed' : 'Go to Messages / DM',
            icon: Icon(_isMessagesView ? Icons.dynamic_feed : Icons.mail_outline),
            onPressed: () => _switchPlatform(_activePlatform, messages: !_isMessagesView),
          ),
          IconButton(
            tooltip: 'Reload & Re-inject AI Badge',
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.reload(),
          ),
        ],
        bottom: _progress > 0 && _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress / 100),
              )
            : null,
      ),
      body: _bridgeScript.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : WebViewWidget(controller: _controller),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryIndigo,
        foregroundColor: Colors.white,
        onPressed: () {
          _openAiAssistant(
            WebComposerContext(
              platform: _activePlatform.id,
              mode: _isMessagesView ? 'dm' : 'comment',
              postText: '',
              author: '',
              currentDraft: '',
              threadUrl: '',
              editorId: '',
            ),
          );
        },
        icon: const Icon(Icons.auto_awesome),
        label: const Text('AI Assist'),
      ),
    );
  }
}
