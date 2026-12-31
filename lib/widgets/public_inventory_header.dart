import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_colors.dart';
import '../utils/responsive.dart';

class PublicInventoryHeader extends StatelessWidget {
  final VoidCallback onBack;
  final String title;
  final String subtitle;
  final String backTooltip;

  const PublicInventoryHeader({
    super.key,
    required this.onBack,
    required this.title,
    required this.subtitle,
    required this.backTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark ? AppColors.paper : AppColors.charcoal;

    return Padding(
      padding: Responsive.adaptivePadding(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSecondary : AppColors.silk,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.paleGold,
              ),
            ),
            child: IconButton(
              tooltip: backTooltip,
              onPressed: onBack,
              icon: Icon(Icons.arrow_back, color: foreground),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'INVENTARIS BALAI PELATIHAN KESEHATAN',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: foreground,
                      fontSize: Responsive.isMobile(context) ? 20 : 24,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'PROVINSI RIAU',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: foreground,
                      fontSize: Responsive.isMobile(context) ? 20 : 24,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isDark ? AppColors.silk : AppColors.textGray,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => context.go('/login'),
            style: OutlinedButton.styleFrom(
              minimumSize: Size(Responsive.isMobile(context) ? 64 : 82, 44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              side: BorderSide(
                color: isDark ? AppColors.paleGold : AppColors.charcoal,
              ),
              foregroundColor: isDark ? AppColors.paleGold : AppColors.charcoal,
            ),
            child: const Text(
              'LOGIN',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
