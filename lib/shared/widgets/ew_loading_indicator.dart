import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Standardized loading indicator for inline sections and full-screen states.
class EwLoadingIndicator extends StatelessWidget {
  const EwLoadingIndicator({
    super.key,
    this.message,
    this.centered = true,
    this.color = AppColors.primaryNavy,
  });

  final String? message;
  final bool centered;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(
          color: color,
          strokeWidth: 3,
        ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Text(
            message!,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );

    if (!centered) return content;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: content,
      ),
    );
  }
}
