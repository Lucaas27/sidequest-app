import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/wording/connection_wording.dart';
import '../application/delete_my_data.dart';

/// The "Delete my data" action under the Account card. Always shown. It asks
/// first, then runs [onDelete] and says how it went.
class DeleteDataSection extends StatefulWidget {
  const DeleteDataSection({
    required this.authService,
    required this.onDelete,
    super.key,
  });

  final AuthService authService;
  final DeleteMyData onDelete;

  @override
  State<DeleteDataSection> createState() => _DeleteDataSectionState();
}

class _DeleteDataSectionState extends State<DeleteDataSection> {
  AuthState _auth = const SignedOut();
  StreamSubscription<AuthState>? _sub;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _sub = widget.authService.authState.listen((s) {
      if (mounted) setState(() => _auth = s);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _tap() async {
    final signedIn = _auth is SignedIn;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmDialog(signedIn: signedIn),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    DeleteDataOutcome outcome;
    try {
      outcome = await widget.onDelete(signedIn: signedIn);
    } catch (_) {
      outcome = DeleteDataOutcome.failed;
    }
    if (mounted) setState(() => _busy = false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(_message(outcome))));
  }

  static String _message(DeleteDataOutcome outcome) => switch (outcome) {
    DeleteDataOutcome.accountDeleted =>
      'Your account and data are deleted. You are signed out.',
    DeleteDataOutcome.deviceCleared => 'Your data on this phone is deleted.',
    DeleteDataOutcome.unavailable =>
      'Deleting your account is not available yet. Nothing was removed. '
          'Please try again later.',
    DeleteDataOutcome.signedOut =>
      'You were signed out, so nothing was removed. Sign in and try again.',
    DeleteDataOutcome.offline => ConnectionWording.deleteNeedsConnection,
    DeleteDataOutcome.failed =>
      'Something went wrong, so nothing was removed. Please try again.',
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.x2),
      child: SizedBox(
        width: double.infinity,
        child: TextButton(
          key: const Key('deleteMyData'),
          onPressed: _busy ? null : _tap,
          style: TextButton.styleFrom(
            foregroundColor: scheme.error,
            minimumSize: const Size(48, 48),
            alignment: Alignment.centerLeft,
          ),
          child: Text(_busy ? 'Deleting…' : 'Delete my data'),
        ),
      ),
    );
  }
}

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({required this.signedIn});

  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Delete my data?'),
      content: Text(
        signedIn
            ? 'This removes your account, your synced saved spots and '
                  'preferences, and everything Sidequest keeps on this phone. '
                  'It cannot be undone.'
            : 'This removes everything Sidequest keeps on this phone: saved '
                  'spots, recently viewed, defaults and settings. It cannot '
                  'be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('confirmDeleteMyData'),
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: scheme.error),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}
