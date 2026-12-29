import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  bool _saving = false;
  bool _testing = false;
  String? _testResult;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>().settings;
    _modelCtrl.text = s.preferredModel;
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateSetting(Map<String, dynamic> patch) async {
    setState(() => _saving = true);
    try {
      final state = context.read<AppState>();
      await state.api.updateSettings(patch);
      await state.refreshSettings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings updated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _testAi() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    try {
      final res = await context.read<AppState>().api.testAiConnection();
      setState(() {
        _testResult = 'OK (${res['provider']} / ${res['model']}): "${res['comment']}"';
      });
    } catch (e) {
      setState(() => _testResult = 'Error: $e');
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final usage = state.usage;
    final settings = state.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard & Settings'),
        actions: [
          IconButton(
            tooltip: 'Refresh Account',
            icon: const Icon(Icons.refresh),
            onPressed: state.refreshAccount,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Account & Usage Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryIndigo,
                        foregroundColor: Colors.white,
                        child: Text(
                          (state.user?.fullName.isNotEmpty == true ? state.user!.fullName[0] : 'U').toUpperCase(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.user?.fullName ?? 'Account',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(state.user?.email ?? '', style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      if (usage != null)
                        Chip(
                          label: Text(usage.planName.toUpperCase()),
                          backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.12),
                        ),
                    ],
                  ),
                  if (usage != null) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Monthly AI Quota', style: TextStyle(fontWeight: FontWeight.w600)),
                        Text('${usage.used} / ${usage.limit}'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: usage.ratio,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Day / Night Theme
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Appearance (Day / Night)', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.light, label: Text('Day'), icon: Icon(Icons.light_mode, size: 16)),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Night'), icon: Icon(Icons.dark_mode, size: 16)),
                      ButtonSegment(value: ThemeMode.system, label: Text('Auto'), icon: Icon(Icons.brightness_auto, size: 16)),
                    ],
                    selected: {state.themeMode},
                    onSelectionChanged: (s) => state.setThemeMode(s.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Platform Toggles
          Card(
            child: Column(
              children: [
                const ListTile(
                  title: Text('Active Social Platforms', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Show floating AI badge inside Smart Social Browser'),
                ),
                SwitchListTile(
                  title: const Text('LinkedIn'),
                  value: settings.enabledLinkedIn,
                  onChanged: (v) => _updateSetting({'enabledLinkedIn': v}),
                ),
                SwitchListTile(
                  title: const Text('Facebook'),
                  value: settings.enabledFacebook,
                  onChanged: (v) => _updateSetting({'enabledFacebook': v}),
                ),
                SwitchListTile(
                  title: const Text('Instagram'),
                  value: settings.enabledInstagram,
                  onChanged: (v) => _updateSetting({'enabledInstagram': v}),
                ),
                SwitchListTile(
                  title: const Text('X (Twitter)'),
                  value: settings.enabledX,
                  onChanged: (v) => _updateSetting({'enabledX': v}),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // AI Provider & BYOK
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('AI Engine & BYOK Key', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: ['groq', 'gemini', 'openrouter', 'cloudflare', 'custom'].contains(settings.preferredProvider)
                        ? settings.preferredProvider
                        : 'groq',
                    decoration: const InputDecoration(labelText: 'AI Provider'),
                    items: const [
                      DropdownMenuItem(value: 'groq', child: Text('Groq (Ultra-Fast)')),
                      DropdownMenuItem(value: 'gemini', child: Text('Google Gemini')),
                      DropdownMenuItem(value: 'openrouter', child: Text('OpenRouter')),
                      DropdownMenuItem(value: 'cloudflare', child: Text('Cloudflare Workers AI')),
                      DropdownMenuItem(value: 'custom', child: Text('Custom OpenAI Endpoint (Premium)')),
                    ],
                    onChanged: (v) {
                      if (v != null) _updateSetting({'preferredProvider': v});
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _modelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Preferred Model (Optional)',
                      hintText: 'Leave blank for default recommended model',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _apiKeyCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: settings.hasApiKey
                          ? 'Update API Key (Saved: ${settings.apiKeyHint})'
                          : 'Personal API Key (BYOK Optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: _saving
                              ? null
                              : () => _updateSetting({
                                    'preferredModel': _modelCtrl.text.trim(),
                                    if (_apiKeyCtrl.text.trim().isNotEmpty) 'apiKey': _apiKeyCtrl.text.trim(),
                                  }),
                          child: const Text('Save AI Config'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _testing ? null : _testAi,
                        child: Text(_testing ? 'Testing...' : 'Test AI'),
                      ),
                    ],
                  ),
                  if (_testResult != null) ...[
                    const SizedBox(height: 10),
                    Text(_testResult!, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Upgrade & Legal Links
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.open_in_new),
                  title: const Text('Manage Subscription on Web'),
                  onTap: () => launchUrl(
                    Uri.parse('${state.api.baseUrl}/dashboard/subscription'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  onTap: () => launchUrl(
                    Uri.parse(AppConfig.privacyPolicyUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.redAccent),
                  title: const Text('Sign Out', style: TextStyle(color: Colors.redAccent)),
                  onTap: state.logout,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${AppConfig.appName} v${AppConfig.appVersion}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
