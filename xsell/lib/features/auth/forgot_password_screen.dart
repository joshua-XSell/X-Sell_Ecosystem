import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:xsell/core/theme.dart';

import 'dart:async';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

enum _ResetStep { email, otp, newPassword }

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  _ResetStep _step = _ResetStep.email;
  bool _loading = false;
  String? _error;
  bool _useOtpCode = false;

  late final VideoPlayerController _bgController;
  bool _bgReady = false;
  String? _bgError;

  static const String _bgVideoAsset = 'assets/background_video.mp4';
  static const String _logoAsset = 'assets/Artboard 1 copy 4-cropped.svg';
  static const String _emailRedirectTo =
      'com.example.xsell://login-callback/forgot-password';

  SupabaseClient get _client => Supabase.instance.client;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _bgController = VideoPlayerController.asset(_bgVideoAsset);
    _initBackgroundVideo();

    final existingSession = _client.auth.currentSession;
    if (existingSession != null) {
      _step = _ResetStep.newPassword;
    }

    _authSub = _client.auth.onAuthStateChange.listen((data) {
      if (!mounted) return;
      final event = data.event;
      final session = data.session;
      if (session == null) return;

      if (event == AuthChangeEvent.signedIn ||
          event == AuthChangeEvent.passwordRecovery) {
        setState(() {
          _step = _ResetStep.newPassword;
          _error = null;
        });
      }
    });
  }

  Future<void> _initBackgroundVideo() async {
    try {
      await rootBundle.load(_bgVideoAsset);
      await _bgController.initialize();
      await _bgController.setLooping(true);
      await _bgController.setVolume(0);
      await _bgController.play();
      if (!mounted) return;
      setState(() {
        _bgReady = true;
        _bgError = null;
      });
    } catch (e) {
      debugPrint('Forgot password background video failed: $e');
      if (!mounted) return;
      setState(() {
        _bgReady = false;
        _bgError = e.toString();
      });
    }
  }

  Future<void> _resendOtp() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _client.auth.signInWithOtp(
        email: _emailController.text.trim(),
        shouldCreateUser: false,
        emailRedirectTo: _emailRedirectTo,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('OTP sent to your email.')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  String get _title {
    switch (_step) {
      case _ResetStep.email:
        return _useOtpCode ? 'Forgot Password' : 'Reset Password';
      case _ResetStep.otp:
        return 'Enter OTP';
      case _ResetStep.newPassword:
        return 'Set New Password';
    }
  }

  Future<void> _sendResetLink() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _client.auth.resetPasswordForEmail(
        _emailController.text.trim(),
        redirectTo: _emailRedirectTo,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset link sent. Open the link to continue.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _client.auth.signInWithOtp(
        email: _emailController.text.trim(),
        shouldCreateUser: false,
        emailRedirectTo: _emailRedirectTo,
      );

      if (!mounted) return;
      setState(() => _step = _ResetStep.otp);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('OTP sent to your email.')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _client.auth.verifyOTP(
        email: _emailController.text.trim(),
        token: _otpController.text.trim(),
        type: OtpType.email,
      );

      if (!mounted) return;
      setState(() => _step = _ResetStep.newPassword);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP verified. Set a new password.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setNewPassword() async {
    if (!_formKey.currentState!.validate()) return;

    final pass = _passwordController.text;
    final confirm = _confirmPasswordController.text;
    if (pass != confirm) {
      setState(() => _error = 'Passwords do not match');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _client.auth.updateUser(UserAttributes(password: pass));

      await _client.auth.signOut();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated. Please login again.')),
      );
      context.go('/login');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildFields() {
    switch (_step) {
      case _ResetStep.email:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter email' : null,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _loading
                  ? null
                  : () {
                      setState(() {
                        _error = null;
                        _useOtpCode = !_useOtpCode;
                      });
                    },
              child: Text(
                _useOtpCode ? 'Use reset link instead' : 'Use OTP code instead',
              ),
            ),
          ],
        );
      case _ResetStep.otp:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'OTP Code'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter OTP' : null,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _loading ? null : _resendOtp,
              child: const Text('Resend OTP'),
            ),
          ],
        );
      case _ResetStep.newPassword:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
              validator: (v) => v == null || v.isEmpty
                  ? 'Enter password'
                  : (v.length < 6 ? 'Minimum 6 characters' : null),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm password'),
              validator: (v) => v == null || v.isEmpty
                  ? 'Confirm password'
                  : (v.length < 6 ? 'Minimum 6 characters' : null),
            ),
          ],
        );
    }
  }

  void _goBackStep() {
    setState(() {
      _error = null;
      switch (_step) {
        case _ResetStep.email:
          context.pop();
          return;
        case _ResetStep.otp:
          _step = _ResetStep.email;
          _otpController.clear();
          return;
        case _ResetStep.newPassword:
          _step = _ResetStep.otp;
          _passwordController.clear();
          _confirmPasswordController.clear();
          return;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final actionLabel = switch (_step) {
      _ResetStep.email => _useOtpCode ? 'Send OTP' : 'Send reset link',
      _ResetStep.otp => 'Verify OTP',
      _ResetStep.newPassword => 'Update Password',
    };

    final action = switch (_step) {
      _ResetStep.email => _useOtpCode ? _sendOtp : _sendResetLink,
      _ResetStep.otp => _verifyOtp,
      _ResetStep.newPassword => _setNewPassword,
    };

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: _bgReady
                ? FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _bgController.value.size.width,
                      height: _bgController.value.size.height,
                      child: VideoPlayer(_bgController),
                    ),
                  )
                : Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppTheme.brandDark, Colors.black],
                      ),
                    ),
                  ),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.45)),
          ),
          if (!_bgReady && _bgError != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                child: Text(
                  _bgError!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Card(
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 24),
                          Center(
                            child: SvgPicture.asset(
                              _logoAsset,
                              height: 56,
                              color: AppTheme.brand,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _title,
                            style: theme.textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          _buildFields(),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _loading ? null : action,
                            child: _loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(actionLabel),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _loading ? null : _goBackStep,
                            child: Text(
                              _step == _ResetStep.email
                                  ? 'Back to login'
                                  : 'Back',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
