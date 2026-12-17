import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/wording/connection_wording.dart';

/// Seconds before "Resend code" appears.
const int resendDelaySeconds = 60;

/// Plain-words message for each failure.
String authErrorMessage(AuthResult result, {required bool codeStep}) =>
    switch (result) {
      AuthResult.success => '',
      AuthResult.invalidEmail =>
        'That email does not look right. Check it '
            'and try again.',
      AuthResult.wrongCode =>
        'That code is wrong or has expired. Check it '
            'or ask for a new code.',
      AuthResult.tooManyRequests =>
        'Too many tries. Wait a few minutes and '
            'try again.',
      AuthResult.offline => ConnectionWording.noConnection,
    };

/// Opens the two-step sign-in sheet: email, then the 6-digit code.
Future<void> showSignInSheet(BuildContext context, AuthService auth) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: scheme.surfaceContainerLow,
    constraints: const BoxConstraints(maxWidth: AppSpacing.maxColumnWidth),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (_) => SignInSheet(auth: auth),
  );
}

class SignInSheet extends StatefulWidget {
  const SignInSheet({required this.auth, super.key});

  final AuthService auth;

  @override
  State<SignInSheet> createState() => _SignInSheetState();
}

class _SignInSheetState extends State<SignInSheet> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _codeStep = false;
  bool _busy = false;
  bool _canResend = false;
  String? _error;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _timer?.cancel();
    _canResend = false;
    _timer = Timer(const Duration(seconds: resendDelaySeconds), () {
      if (mounted) setState(() => _canResend = true);
    });
  }

  Future<void> _sendCode({required bool resend}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.auth.sendEmailCode(_email.text.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result == AuthResult.success) {
        _codeStep = true;
        if (resend) _code.clear();
        _startResendTimer();
      } else {
        _error = authErrorMessage(result, codeStep: _codeStep);
      }
    });
  }

  Future<void> _verify() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.auth.verifyEmailCode(
      _email.text.trim(),
      _code.text.trim(),
    );
    if (!mounted) return;
    if (result == AuthResult.success) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = authErrorMessage(result, codeStep: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.x6,
        AppSpacing.pageMargin,
        AppSpacing.x6 + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _codeStep ? 'Enter your code' : 'Sign in or create account',
            style: text.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            _codeStep
                ? 'We sent a 6-digit code to ${_email.text.trim()}.'
                : 'Enter your email. We will send you a 6-digit code.',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.x4),
          if (_codeStep)
            TextField(
              key: const Key('code-field'),
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: const InputDecoration(labelText: '6-digit code'),
              onChanged: (_) => setState(() {}),
            )
          else
            TextField(
              key: const Key('email-field'),
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
              onChanged: (_) => setState(() {}),
            ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.x2),
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: text.bodyMedium?.copyWith(color: scheme.error),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.x4),
          if (_codeStep) ...[
            FilledButton(
              onPressed: _busy || _code.text.trim().length != 6
                  ? null
                  : _verify,
              child: _BusyLabel(
                busy: _busy,
                idle: 'Verify',
                working: 'Checking code…',
              ),
            ),
            if (_canResend)
              TextButton(
                onPressed: _busy ? null : () => _sendCode(resend: true),
                child: const Text('Resend code'),
              ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _codeStep = false;
                      _error = null;
                      _timer?.cancel();
                    }),
              child: const Text('Use a different email'),
            ),
          ] else
            FilledButton(
              onPressed: _busy || _email.text.trim().isEmpty
                  ? null
                  : () => _sendCode(resend: false),
              child: _BusyLabel(
                busy: _busy,
                idle: 'Continue',
                working: 'Sending code…',
              ),
            ),
        ],
      ),
    );
  }
}

/// A button label that shows a small spinner and what is happening while the
/// sheet waits for the sign-in service.
class _BusyLabel extends StatelessWidget {
  const _BusyLabel({
    required this.busy,
    required this.idle,
    required this.working,
  });

  final bool busy;
  final String idle;
  final String working;

  @override
  Widget build(BuildContext context) {
    if (!busy) return Text(idle);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: AppSpacing.x2),
        Text(working),
      ],
    );
  }
}
