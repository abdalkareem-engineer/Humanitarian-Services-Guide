import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../l10n/app_localizations.dart';

/// A small icon button that signs the user out, after a confirmation
/// dialog. Placed anywhere in the app — AuthGate (in main.dart) is
/// listening to Firebase's auth state continuously, so once this
/// completes, the whole app switches back to the login screen on its
/// own; this widget doesn't need to navigate anywhere itself.
class SignOutButton extends StatelessWidget {
  const SignOutButton({super.key});

  Future<void> _confirmAndSignOut(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.confirmSignOutTitle),
        content: Text(l10n.confirmSignOutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.signOut, style: TextStyle(color: Colors.red.shade700)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await AuthService().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return IconButton(
      tooltip: l10n.signOut,
      icon: const Icon(Icons.logout),
      onPressed: () => _confirmAndSignOut(context),
    );
  }
}