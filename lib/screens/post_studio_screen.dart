import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';

class PostStudioScreen extends StatefulWidget {
  const PostStudioScreen({super.key});

  @override
  State<PostStudioScreen> createState() => _PostStudioScreenState();
}

class _PostStudioScreenState extends State<PostStudioScreen> {
  final _ideaCtrl = TextEditingController();
  final _keywordsCtrl = TextEditingController();
  final Set<String> _selectedPlatforms = {'linkedin', 'x'};

  List<String> _hooks = [];
  Map<String, String> _variants = {};
  String _masterDraft = '';
  bool _loadingHooks = false;
  bool _repurposing = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _ideaCtrl.dispose();
    _keywordsCtrl.dispose();
    super.dispose();
  }

  Future<void> _optimizeHooks() async {
    if (_ideaCtrl.text.trim().length < 4) {
      setState(() => _error = 'Enter at least 4 characters for your post idea.');
      return;
    }
    setState(() {
      _loadingHooks = true;
      _error = null;
    });
    try {
      final hooks = await context.read<AppState>().api.optimizeHooks(
            idea: _ideaCtrl.text.trim(),
            keywords: _keywordsCtrl.text.trim(),
          );
      setState(() => _hooks = hooks);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingHooks = false);
    }
  }

  Future<void> _repurpose() async {
    if (_ideaCtrl.text.trim().length < 4) {
      setState(() => _error = 'Enter your topic or rough post draft first.');
      return;
    }
    setState(() {
      _repurposing = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      final res = await state.api.repurposePost(
        coreContent: _ideaCtrl.text.trim(),
        platforms: _selectedPlatforms.toList(),
        generationMode: 'idea',
        keywords: _keywordsCtrl.text.trim(),
      );
      final rawVariants = (res['variants'] as Map?) ?? const {};
      setState(() {
        _masterDraft = (res['masterDraft'] ?? '').toString();
        _variants = rawVariants.map((k, v) => MapEntry(k.toString(), v.toString()));
      });
      state.updateUsageFromResponse(res['usage']);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _repurposing = false);
    }
  }

  Future<void> _saveOrPublish(String action) async {
    if (_masterDraft.isEmpty && _ideaCtrl.text.trim().isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      String? scheduledIso;
      if (action == 'schedule') {
        scheduledIso = DateTime.now().add(const Duration(hours: 2)).toUtc().toIso8601String();
      }
      await state.api.createPost(
        action: action,
        coreContent: _masterDraft.isNotEmpty ? _masterDraft : _ideaCtrl.text.trim(),
        platforms: _selectedPlatforms.toList(),
        variants: _variants,
        scheduledFor: scheduledIso,
      );
      await state.refreshScheduledPosts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Post action "$action" completed!')),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Post Studio & Scheduler')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Idea or Core Post Draft', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _ideaCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Write a rough idea or draft to repurpose across LinkedIn, X, Facebook & Instagram...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _keywordsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'SEO / GEO Keywords (Optional)',
                      hintText: 'e.g., SaaS growth, LinkedIn strategy',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: ['linkedin', 'x', 'facebook', 'instagram'].map((p) {
                      return FilterChip(
                        label: Text(p.toUpperCase()),
                        selected: _selectedPlatforms.contains(p),
                        onSelected: (sel) {
                          setState(() {
                            if (sel) {
                              _selectedPlatforms.add(p);
                            } else if (_selectedPlatforms.length > 1) {
                              _selectedPlatforms.remove(p);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _loadingHooks ? null : _optimizeHooks,
                          icon: const Icon(Icons.lightbulb_outline, size: 18),
                          label: Text(_loadingHooks ? 'Finding...' : 'SEO Hooks'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _repurposing ? null : _repurpose,
                          icon: const Icon(Icons.auto_awesome, size: 18),
                          label: Text(_repurposing ? 'Creating...' : 'Repurpose'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_hooks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Suggested Viral Hooks (Tap to use)', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ..._hooks.map((h) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.bolt, size: 18),
                          title: Text(h),
                          onTap: () => setState(() => _ideaCtrl.text = '$h\n\n${_ideaCtrl.text}'),
                        )),
                  ],
                ),
              ),
            ),
          ],
          if (_variants.isNotEmpty) ...[
            const SizedBox(height: 14),
            ..._variants.entries.map((entry) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Chip(label: Text(entry.key.toUpperCase())),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.copy, size: 18),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: entry.value));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('${entry.key.toUpperCase()} variant copied!')),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SelectableText(entry.value),
                      ],
                    ),
                  ),
                )),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => _saveOrPublish('draft'),
                    child: const Text('Save Draft'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => _saveOrPublish('schedule'),
                    child: const Text('Schedule (+2h)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : () => _saveOrPublish('publish_now'),
                    child: const Text('Publish'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Text('Scheduled & Saved Posts', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (state.scheduledPosts.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No scheduled or saved posts yet.'),
              ),
            )
          else
            ...state.scheduledPosts.map((post) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(post.coreContent, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${post.platforms.join(", ").toUpperCase()} • ${post.status.toUpperCase()}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await state.api.deletePost(post.id);
                        await state.refreshScheduledPosts();
                      },
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
