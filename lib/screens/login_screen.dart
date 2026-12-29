import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _serverCtrl = TextEditingController();

  bool _isSignup = false;
  bool _otpSent = false;
  bool _loading = false;
  bool _showServerSettings = false;
  String? _statusMessage;
  String? _errorMessage;

  String? _pairingCode;
  Timer? _pairTimer;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _serverCtrl.text = state.api.baseUrl;
  }

  @override
  void dispose() {
    _pairTimer?.cancel();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _otpCtrl.dispose();
    _serverCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      final state = context.read<AppState>();
      if (_serverCtrl.text.trim().isNotEmpty) {
        await state.setBaseUrl(_serverCtrl.text.trim());
      }
      final res = await state.api.requestEmailOtp(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        purpose: _isSignup ? 'signup' : 'login',
        fullName: _isSignup ? _nameCtrl.text : null,
      );
      setState(() {
        _otpSent = true;
        _statusMessage = (res['message'] ?? 'Verification code sent to your email.').toString();
        if (res['devPreviewCode'] != null) {
          _otpCtrl.text = res['devPreviewCode'].toString();
        }
      });
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final state = context.read<AppState>();
      final deviceId = await state.storage.getDeviceId();
      final res = await state.api.verifyEmailOtp(
        email: _emailCtrl.text,
        code: _otpCtrl.text,
        deviceIdentifier: deviceId,
        purpose: _isSignup ? 'signup' : 'login',
      );
      final token = res['accessToken']?.toString() ?? '';
      if (token.isEmpty) {
        throw Exception('Server did not return a mobile access token. Please use 1-Tap Browser Connect below.');
      }
      await state.completeLoginWithToken(token);
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startQuickBrowserConnect() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _statusMessage = null;
    });
    try {
      final state = context.read<AppState>();
      if (_serverCtrl.text.trim().isNotEmpty) {
        await state.setBaseUrl(_serverCtrl.text.trim());
      }
      final deviceId = await state.storage.getDeviceId();
      final res = await state.api.startDevicePairing(
        deviceIdentifier: deviceId,
        deviceName: 'Social Engage Mobile App',
      );
      final code = res['code'].toString();
      setState(() {
        _pairingCode = code;
        _statusMessage = 'Approve pairing code $code in your browser to connect automatically.';
      });

      final connectUri = Uri.parse(
        '${state.api.baseUrl}/extension-connect?code=$code&deviceName=${Uri.encodeComponent("Social Engage Mobile App")}',
      );
      await launchUrl(connectUri, mode: LaunchMode.externalApplication);

      _pairTimer?.cancel();
      _pairTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
        if (!mounted || _pairingCode == null) {
          timer.cancel();
          return;
        }
        try {
          final poll = await state.api.pollDevicePairing(_pairingCode!);
          if (poll['status'] == 'approved' && poll['accessToken'] != null) {
            timer.cancel();
            await state.completeLoginWithToken(poll['accessToken'].toString());
          }
        } catch (_) {}
      });
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = context.watch<AppState>();

    return Scaffold(
      body: Stack(
        children: [
          if (isDark)
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.85),
                    radius: 1.25,
                    colors: [Color(0x386366F1), Color(0x1822D3EE), AppTheme.bgCanvasDark],
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const BrandLogoWidget(iconSize: 30, fontSize: 17),
                      IconButton(
                        tooltip: isDark ? 'Switch to Day Mode' : 'Switch to Night Mode',
                        icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                        onPressed: () => state.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(
                              child: BrandPillBadge(
                                label: 'LinkedIn • Facebook • Instagram • X',
                                icon: Icons.auto_awesome,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _isSignup ? 'Create Your Workspace' : 'Welcome Back',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Sign in to sync your Brand Voice, AI Comment Studio, Post Studio & Smart Social Browser.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark ? AppTheme.textMutedDark : AppTheme.textMutedLight,
                              ),
                            ),
                            const SizedBox(height: 20),
                            GlassCard(
                              highlightBorder: true,
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _isSignup ? 'Sign Up with Email' : 'Sign In with Email',
                                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: _loading
                                            ? null
                                            : () => setState(() {
                                                  _isSignup = !_isSignup;
                                                  _otpSent = false;
                                                  _errorMessage = null;
                                                }),
                                        child: Text(_isSignup ? 'Sign In' : 'Create Account'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (_isSignup) ...[
                                    TextField(
                                      controller: _nameCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'Full Name',
                                        prefixIcon: Icon(Icons.person_outline, size: 19),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  TextField(
                                    controller: _emailCtrl,
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: const InputDecoration(
                                      labelText: 'Email Address',
                                      prefixIcon: Icon(Icons.email_outlined, size: 19),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _passwordCtrl,
                                    obscureText: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Password (min 8 chars)',
                                      prefixIcon: Icon(Icons.lock_outline, size: 19),
                                    ),
                                  ),
                                  if (_otpSent) ...[
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _otpCtrl,
                                      keyboardType: TextInputType.number,
                                      maxLength: 6,
                                      decoration: const InputDecoration(
                                        labelText: '6-Digit Verification Code',
                                        prefixIcon: Icon(Icons.verified_user_outlined, size: 19),
                                      ),
                                    ),
                                  ],
                                  if (_errorMessage != null) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      _errorMessage!,
                                      style: TextStyle(color: theme.colorScheme.error, fontSize: 12.5),
                                    ),
                                  ],
                                  if (_statusMessage != null) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      _statusMessage!,
                                      style: const TextStyle(color: AppTheme.emerald, fontSize: 12.5),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  NeonButton(
                                    loading: _loading,
                                    onPressed: _otpSent ? _verifyOtp : _requestOtp,
                                    child: Text(_otpSent ? 'Verify & Sign In' : 'Send 6-Digit Code'),
                                  ),
                                  const SizedBox(height: 14),
                                  const Divider(),
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    onPressed: _loading ? null : _startQuickBrowserConnect,
                                    icon: const Icon(Icons.qr_code_2, size: 18),
                                    label: Text(
                                      _pairingCode == null
                                          ? '1-Tap Connect via Browser (Google / LinkedIn)'
                                          : 'Waiting for Approval ($_pairingCode)...',
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextButton.icon(
                                    onPressed: () => setState(() => _showServerSettings = !_showServerSettings),
                                    icon: const Icon(Icons.dns_outlined, size: 16),
                                    label: const Text('Custom Self-Hosted SaaS URL'),
                                  ),
                                  if (_showServerSettings) ...[
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _serverCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'SaaS Base URL',
                                        hintText: 'https://engage.smartsolx.com',
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
