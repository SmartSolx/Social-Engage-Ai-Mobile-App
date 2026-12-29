import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'brand_widgets.dart';

/// Matches the Chrome Extension Day/Night Popover (`extension/src/content/ui/popover.js`).
class AiAssistantSheet extends StatefulWidget {
  final WebComposerContext composerContext;
  final Future<void> Function(String text) onInsertText;

  const AiAssistantSheet({
    super.key,
    required this.composerContext,
    required this.onInsertText,
  });

  @override
  State<AiAssistantSheet> createState() => _AiAssistantSheetState();
}

class _AiAssistantSheetState extends State<AiAssistantSheet> {
  late String _mode;
  late String _selectedTone;
  late TextEditingController _contextCtrl;
  late TextEditingController _draftCtrl;
  final _resultCtrl = TextEditingController();

  bool _loading = false;
  bool _syncingDm = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _mode = widget.composerContext.mode == 'dm' ? 'dm' : 'comment';
    _selectedTone = _mode == 'dm' ? 'professional' : 'insightful';
    _contextCtrl = TextEditingController(text: widget.composerContext.postText);
    _draftCtrl = TextEditingController(text: widget.composerContext.currentDraft);
  }

  @override
  void dispose() {
    _contextCtrl.dispose();
    _draftCtrl.dispose();
    _resultCtrl.dispose();
    super.dispose();
  }

  Future<void> _generateWithTone(String toneId) async {
    setState(() {
      _selectedTone = toneId;
      _loading = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      Map<String, dynamic> res;
      if (_mode == 'rewrite') {
        final textToRewrite = _draftCtrl.text.trim().isNotEmpty
            ? _draftCtrl.text.trim()
            : _contextCtrl.text.trim();
        res = await state.api.rewriteText(
          platform: widget.composerContext.platform,
          draftText: textToRewrite,
          tone: toneId,
        );
        _resultCtrl.text = (res['rewritten'] ?? '').toString();
      } else if (_mode == 'dm') {
        res = await state.api.generateInboxReply(
          platform: widget.composerContext.platform,
          tone: toneId,
          incomingMessage: _contextCtrl.text.trim(),
          senderName: widget.composerContext.author,
        );
        _resultCtrl.text = (res['reply'] ?? '').toString();
      } else {
        res = await state.api.generateComment(
          platform: widget.composerContext.platform,
          tone: toneId,
          postText: _contextCtrl.text.trim(),
          postAuthor: widget.composerContext.author,
        );
        _resultCtrl.text = (res['comment'] ?? '').toString();
      }
      state.updateUsageFromResponse(res['usage']);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _syncDmToStudio() async {
    if (_contextCtrl.text.trim().isEmpty) return;
    setState(() => _syncingDm = true);
    try {
      final state = context.read<AppState>();
      await state.api.syncInboxMessage(
        platform: widget.composerContext.platform,
        senderName: widget.composerContext.author.isEmpty ? 'Contact' : widget.composerContext.author,
        messageText: _contextCtrl.text.trim(),
        threadUrl: widget.composerContext.threadUrl,
      );
      await state.refreshInboxMessages();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('DM synced to your Social Engage Studio!')),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _syncingDm = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tones = _mode == 'dm' ? AppConfig.inboxTones : AppConfig.commentTones;
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0x4494A3B8) : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              children: [
                const BrandLogoWidget(iconSize: 24, fontSize: 14),
                const SizedBox(width: 8),
                BrandPillBadge(
                  label: widget.composerContext.platform.toUpperCase(),
                  color: AppTheme.accentCyan,
                ),
                const Spacer(),
                IconButton(
                  tooltip: isDark ? 'Day Mode' : 'Night Mode',
                  icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20),
                  onPressed: () => state.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'comment', label: Text('Comment')),
                ButtonSegment(value: 'dm', label: Text('DM Reply')),
                ButtonSegment(value: 'rewrite', label: Text('Rewrite')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) {
                setState(() {
                  _mode = s.first;
                  _selectedTone = _mode == 'dm' ? 'professional' : 'insightful';
                });
              },
            ),
            const SizedBox(height: 12),
            if (_mode == 'rewrite')
              TextField(
                controller: _draftCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Your Draft Text to Polish',
                  hintText: 'Write or edit your rough draft...',
                ),
              )
            else
              TextField(
                controller: _contextCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _mode == 'dm' ? 'Detected DM Message' : 'Detected Post Context',
                  hintText: 'Auto-detected from page (or paste here)...',
                ),
              ),
            const SizedBox(height: 12),
            // 2-Column Extension-Style Tone Card Grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tones.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.45,
              ),
              itemBuilder: (_, idx) {
                final t = tones[idx];
                final active = _selectedTone == t.id;
                return InkWell(
                  onTap: _loading ? null : () => _generateWithTone(t.id),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: active
                          ? (isDark ? const Color(0x2E22D3EE) : const Color(0x184F46E5))
                          : (isDark ? AppTheme.bgInputDark : const Color(0xFFF8FAFC)),
                      border: Border.all(
                        color: active
                            ? (isDark ? AppTheme.accentCyan : const Color(0xFF4F46E5))
                            : (isDark ? AppTheme.borderSubtleDark : AppTheme.borderLight),
                        width: active ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${t.emoji} ${t.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: active && isDark ? AppTheme.accentCyan : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t.hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: isDark ? AppTheme.textMutedDark : AppTheme.textMutedLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12.5)),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: NeonButton(
                    loading: _loading,
                    onPressed: () => _generateWithTone(_selectedTone),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.auto_awesome, size: 17),
                        SizedBox(width: 6),
                        Text('Generate Draft'),
                      ],
                    ),
                  ),
                ),
                if (_mode == 'dm') ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _syncingDm ? null : _syncDmToStudio,
                    child: Text(_syncingDm ? '...' : 'Sync DM'),
                  ),
                ],
              ],
            ),
            if (_resultCtrl.text.isNotEmpty) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _resultCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'AI Draft (Editable before inserting)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _resultCtrl.text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard!')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 17),
                      label: const Text('Copy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: NeonButton(
                      onPressed: () async {
                        await widget.onInsertText(_resultCtrl.text);
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check, size: 17),
                          SizedBox(width: 6),
                          Text('Insert into Box'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
