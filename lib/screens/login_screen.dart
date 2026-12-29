import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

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
        throw Exception('Server did not return a mobile access token. Please use Quick Browser Connect below.');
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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryIndigo, AppTheme.primaryViolet],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.white, size: 32),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Social Engage AI',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'LinkedIn, Facebook, Instagram & X Copilot',
                                style: TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _isSignup ? 'Create Account' : 'Sign In to Workspace',
                                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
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
                                child: Text(_isSignup ? 'Have an account?' : 'Create account'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_isSignup) ...[
                            TextField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passwordCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password (min 8 chars)',
                              prefixIcon: Icon(Icons.lock_outline),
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
                                prefixIcon: Icon(Icons.verified_user_outlined),
                              ),
                            ),
                          ],
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _errorMessage!,
                              style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
                            ),
                          ],
                          if (_statusMessage != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _statusMessage!,
                              style: const TextStyle(color: AppTheme.emerald, fontSize: 13),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _loading ? null : (_otpSent ? _verifyOtp : _requestOtp),
                            child: _loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : Text(_otpSent ? 'Verify & Sign In' : 'Send 6-Digit Code'),
                          ),
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _loading ? null : _startQuickBrowserConnect,
                            icon: const Icon(Icons.qr_code_2),
                            label: Text(
                              _pairingCode == null
                                  ? '1-Tap Connect via Browser (Google / LinkedIn)'
                                  : 'Waiting for Approval ($_pairingCode)...',
                            ),
                          ),
                          const SizedBox(height: 8),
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
