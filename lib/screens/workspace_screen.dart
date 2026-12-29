import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';

class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({super.key});

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _openPersonaEditor(BuildContext context, {WritingPersona? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.personaName ?? '');
    final bgCtrl = TextEditingController(text: existing?.professionalBackground ?? '');
    final industryCtrl = TextEditingController(text: existing?.industry ?? '');
    final styleCtrl = TextEditingController(text: existing?.writingStyle ?? '');
    final audienceCtrl = TextEditingController(text: existing?.audience ?? '');
    final customCtrl = TextEditingController(text: existing?.customInstructions ?? '');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null ? 'New Brand Voice Persona' : 'Edit Brand Voice Persona',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Persona Name')),
              const SizedBox(height: 10),
              TextField(controller: bgCtrl, decoration: const InputDecoration(labelText: 'Role / Background')),
              const SizedBox(height: 10),
              TextField(controller: industryCtrl, decoration: const InputDecoration(labelText: 'Industry / Niche')),
              const SizedBox(height: 10),
              TextField(controller: styleCtrl, decoration: const InputDecoration(labelText: 'Writing Style')),
              const SizedBox(height: 10),
              TextField(controller: audienceCtrl, decoration: const InputDecoration(labelText: 'Target Audience')),
              const SizedBox(height: 10),
              TextField(
                controller: customCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Custom AI Instructions'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final state = context.read<AppState>();
                  final p = WritingPersona(
                    id: existing?.id ?? '',
                    personaName: nameCtrl.text.trim().isEmpty ? 'My Voice' : nameCtrl.text.trim(),
                    professionalBackground: bgCtrl.text.trim(),
                    industry: industryCtrl.text.trim(),
                    writingStyle: styleCtrl.text.trim(),
                    preferredTone: existing?.preferredTone ?? 'insightful',
                    audience: audienceCtrl.text.trim(),
                    brandPositioning: existing?.brandPositioning ?? '',
                    customInstructions: customCtrl.text.trim(),
                    isActive: true,
                  );
                  await state.api.savePersona(p, isNew: existing == null);
                  await state.refreshPersonas();
                  if (ctx.mounted) Navigator.pop(ctx, true);
                },
                child: const Text('Save Persona'),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Brand Voice Persona saved!')),
      );
    }
  }

  Future<void> _replyToInboxItem(InboxMessageItem msg) async {
    final state = context.read<AppState>();
    try {
      final res = await state.api.generateInboxReply(
        platform: msg.platform,
        tone: 'professional',
        incomingMessage: msg.messageText,
        senderName: msg.senderName,
      );
      final reply = (res['reply'] ?? '').toString();
      state.updateUsageFromResponse(res['usage']);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('AI Reply to ${msg.senderName}'),
          content: SelectableText(reply),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: reply));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reply copied to clipboard!')),
                );
              },
              child: const Text('Copy Reply'),
            ),
            FilledButton(
              onPressed: () async {
                await state.api.updateInboxStatus(msg.id, 'replied');
                await state.refreshInboxMessages();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Mark Replied'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workspace'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(icon: Icon(Icons.record_voice_over_outlined), text: 'Brand Voice'),
            Tab(icon: Icon(Icons.inbox_outlined), text: 'Synced Inbox'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // Tab 1: Personas
          RefreshIndicator(
            onRefresh: state.refreshPersonas,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Writing Personas (${state.personas.length}/${state.maxPersonas})',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: state.personas.length < state.maxPersonas
                          ? () => _openPersonaEditor(context)
                          : null,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (state.personas.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No writing personas loaded yet.'),
                    ),
                  )
                else
                  ...state.personas.map((p) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(
                            p.isActive ? Icons.check_circle : Icons.person_outline,
                            color: p.isActive ? Colors.green : null,
                          ),
                          title: Text(p.personaName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            [p.professionalBackground, p.industry, p.writingStyle]
                                .where((s) => s.isNotEmpty)
                                .join(' • '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _openPersonaEditor(context, existing: p),
                          ),
                        ),
                      )),
              ],
            ),
          ),

          // Tab 2: Synced Inbox Queue
          RefreshIndicator(
            onRefresh: state.refreshInboxMessages,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (state.usage?.planId == 'free')
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Synced Inbox Queue is available on Pro & Premium plans. You can still use AI Comment & Rewrite inside the Smart Social Browser!',
                      ),
                    ),
                  )
                else if (state.inboxMessages.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No synced DM threads yet. Open any LinkedIn/FB/IG/X DM in the Smart Social Browser and tap "Sync to Studio".',
                      ),
                    ),
                  )
                else
                  ...state.inboxMessages.map((msg) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(msg.senderName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              ),
                              Chip(label: Text(msg.platform.toUpperCase())),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(msg.messageText, maxLines: 3, overflow: TextOverflow.ellipsis),
                          ),
                          trailing: IconButton(
                            tooltip: 'Generate AI Reply',
                            icon: const Icon(Icons.auto_awesome),
                            onPressed: () => _replyToInboxItem(msg),
                          ),
                        ),
                      )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
