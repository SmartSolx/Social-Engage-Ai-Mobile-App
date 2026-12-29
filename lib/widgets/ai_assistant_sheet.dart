import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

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

  Future<void> _generate() async {
    setState(() {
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
          tone: _selectedTone,
        );
        _resultCtrl.text = (res['rewritten'] ?? '').toString();
      } else if (_mode == 'dm') {
        res = await state.api.generateInboxReply(
          platform: widget.composerContext.platform,
          tone: _selectedTone,
          incomingMessage: _contextCtrl.text.trim(),
          senderName: widget.composerContext.author,
        );
        _resultCtrl.text = (res['reply'] ?? '').toString();
      } else {
        res = await state.api.generateComment(
          platform: widget.composerContext.platform,
          tone: _selectedTone,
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
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome, color: AppTheme.primaryIndigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Social Engage AI • ${widget.composerContext.platform.toUpperCase()}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
                  hintText: 'Write or edit your draft...',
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
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: tones.map((t) {
                return ChoiceChip(
                  label: Text('${t.emoji} ${t.label}'),
                  selected: _selectedTone == t.id,
                  onSelected: (_) => setState(() => _selectedTone = t.id),
                );
              }).toList(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13)),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _generate,
                    icon: _loading
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.auto_awesome, size: 18),
                    label: Text(_loading ? 'Generating...' : 'Generate Draft'),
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
                decoration: const InputDecoration(labelText: 'AI Draft (Tap to edit before inserting)'),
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
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        await widget.onInsertText(_resultCtrl.text);
                        if (context.mounted) Navigator.pop(context);
                      },
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Insert into Box'),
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
