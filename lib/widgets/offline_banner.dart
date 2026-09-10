import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../l10n/app_localizations.dart';

/// Thin orange banner shown at the top of a screen whenever the device
/// has no network connection at all. Collapses to nothing (zero
/// height) once connectivity returns — no manual dismiss needed.
///
/// Deliberately doesn't say "no internet" in a scary/blocking way: the
/// app still works offline (cached data, queued actions), so the
/// message reassures the user that what they're seeing is still valid,
/// just not live.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return StreamBuilder<List<ConnectivityResult>>(
      stream: Connectivity().onConnectivityChanged,
      builder: (context, snapshot) {
        final results = snapshot.data;
        // No data yet (first frame) — assume online rather than
        // flashing the banner briefly on every screen open.
        final isOffline = results != null &&
            results.every((r) => r == ConnectivityResult.none);

        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: isOffline
              ? Container(
                  width: double.infinity,
                  color: Colors.orange.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_off, size: 16, color: Colors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l10n.youAreOffline,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        );
      },
    );
  }
}