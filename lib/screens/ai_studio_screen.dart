import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../config/app_config.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class AiStudioScreen extends StatefulWidget {
  const AiStudioScreen({super.key});

  @override
  State<AiStudioScreen> createState() => _AiStudioScreenState();
}

class _AiStudioScreenState extends State<AiStudioScreen> {
  String _mode = 'comment'; // 'comment' | 'dm' | 'rewrite'
  String _platform = 'linkedin';
  String _commentTone = 'insightful';
  String _inboxTone = 'professional';

  final _inputCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _resultCtrl = TextEditingController();

  bool _generating = false;
  String? _error;
  String? _metaInfo;

  @override
  void dispose() {
    _inputCtrl.dispose();
    _authorCtrl.dispose();
    _resultCtrl.dispose();
    super.dispose();
  }

  Future<void> _pasteClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      setState(() => _inputCtrl.text = data.text!.trim());
    }
  }

  Future<void> _generate() async {
    if (_inputCtrl.text.trim().length < 3) {
      setState(() => _error = 'Please paste or write at least 3 characters first.');
      return;
    }
    setState(() {
      _generating = true;
      _error = null;
      _metaInfo = null;
    });
    try {
      final state = context.read<AppState>();
      Map<String, dynamic> res;
      if (_mode == 'comment') {
        res = await state.api.generateComment(
          platform: _platform,
          tone: _commentTone,
          postText: _inputCtrl.text.trim(),
          postAuthor: _authorCtrl.text.trim(),
        );
        _resultCtrl.text = (res['comment'] ?? '').toString();
      } else if (_mode == 'dm') {
        res = await state.api.generateInboxReply(
          platform: _platform,
          tone: _inboxTone,
          incomingMessage: _inputCtrl.text.trim(),
          senderName: _authorCtrl.text.trim(),
        );
        _resultCtrl.text = (res['reply'] ?? '').toString();
      } else {
        res = await state.api.rewriteText(
          platform: _platform,
          draftText: _inputCtrl.text.trim(),
          tone: _commentTone,
        );
        _resultCtrl.text = (res['rewritten'] ?? '').toString();
      }

      state.updateUsageFromResponse(res['usage']);
      state.refreshGenerations();
      setState(() {
        _metaInfo = 'Provider: ${res['provider'] ?? 'AI'} • Mode: ${res['mode'] ?? 'live'}';
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tones = _mode == 'dm' ? AppConfig.inboxTones : AppConfig.commentTones;
    final selectedTone = _mode == 'dm' ? _inboxTone : _commentTone;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Comment & DM Studio'),
        actions: [
          if (state.usage != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(
                label: Text('${state.usage!.used}/${state.usage!.limit}'),
                avatar: const Icon(Icons.bolt, size: 16),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'comment', label: Text('Comment'), icon: Icon(Icons.chat_bubble_outline, size: 16)),
              ButtonSegment(value: 'dm', label: Text('DM Reply'), icon: Icon(Icons.mail_outline, size: 16)),
              ButtonSegment(value: 'rewrite', label: Text('Rewrite'), icon: Icon(Icons.auto_fix_high, size: 16)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConfig.platforms.map((p) {
              final active = _platform == p.id;
              return ChoiceChip(
                label: Text(p.name),
                selected: active,
                onSelected: (_) => setState(() => _platform = p.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _mode == 'comment'
                              ? 'Post Content'
                              : _mode == 'dm'
                                  ? 'Incoming DM / Message'
                                  : 'Your Rough Draft',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _pasteClipboard,
                        icon: const Icon(Icons.content_paste, size: 16),
                        label: const Text('Paste'),
                      ),
                    ],
                  ),
                  TextField(
                    controller: _inputCtrl,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: _mode == 'comment'
                          ? 'Paste LinkedIn, Facebook, Instagram, or X post text...'
                          : _mode == 'dm'
                              ? 'Paste the incoming DM message here...'
                              : 'Write your rough comment or message to polish...',
                    ),
                  ),
                  if (_mode != 'rewrite') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _authorCtrl,
                      decoration: InputDecoration(
                        labelText: _mode == 'comment' ? 'Post Author (Optional)' : 'Sender Name (Optional)',
                        prefixIcon: const Icon(Icons.person_outline, size: 18),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text('Select Tone', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: tones.map((t) {
                      return ChoiceChip(
                        label: Text('${t.emoji} ${t.label}'),
                        selected: selectedTone == t.id,
                        onSelected: (_) => setState(() {
                          if (_mode == 'dm') {
                            _inboxTone = t.id;
                          } else {
                            _commentTone = t.id;
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13)),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _generating ? null : _generate,
                    icon: _generating
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(_generating ? 'Generating...' : 'Generate with AI'),
                  ),
                ],
              ),
            ),
          ),
          if (_resultCtrl.text.isNotEmpty) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle, color: AppTheme.emerald, size: 18),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text('Generated Draft (Editable)', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        IconButton(
                          tooltip: 'Copy',
                          icon: const Icon(Icons.copy, size: 20),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _resultCtrl.text));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied to clipboard!')),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'Share',
                          icon: const Icon(Icons.share, size: 20),
                          onPressed: () => Share.share(_resultCtrl.text),
                        ),
                      ],
                    ),
                    TextField(controller: _resultCtrl, maxLines: 5),
                    if (_metaInfo != null) ...[
                      const SizedBox(height: 8),
                      Text(_metaInfo!, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text('Recent Generations', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (state.generations.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No generations yet. Create your first AI comment or reply above!'),
              ),
            )
          else
            ...state.generations.take(10).map((g) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(g.generatedContent, maxLines: 3, overflow: TextOverflow.ellipsis),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('${g.platform.toUpperCase()} • ${g.tone} • ${g.sentiment}'),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(g.isSaved ? Icons.bookmark : Icons.bookmark_border),
                          onPressed: () async {
                            await state.api.toggleGenerationSaved(g.id, !g.isSaved);
                            await state.refreshGenerations();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 18),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: g.generatedContent));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied!')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
