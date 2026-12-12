import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/network/connectivity_monitor.dart';

/// Non-intrusive top status banner separating network interface loss from
/// backend reachability failure.
class EwConnectivityBanner extends StatelessWidget {
  const EwConnectivityBanner({
    super.key,
    required this.snapshot,
  });

  final NetworkStatusSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    if (!snapshot.showOfflineWarning) {
      return const SizedBox.shrink();
    }

    final isNoInterface = !snapshot.interfaceStatus.hasInterface;
    final message = isNoInterface
        ? 'No network connection detected. Connect to mobile data or Wi-Fi.'
        : 'Network connected, but the eWarrant API is currently unreachable.';

    return Material(
      color: isNoInterface ? AppColors.error : AppColors.warning,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Icon(
                isNoInterface
                    ? Icons.wifi_off_rounded
                    : Icons.cloud_off_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
