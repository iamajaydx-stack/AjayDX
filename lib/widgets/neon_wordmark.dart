import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Compact crisp "AjayDX" branding wordmark with zero blur overhead.
class NeonWordmark extends StatelessWidget {
  const NeonWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: AppColors.geminiBlue.withValues(alpha: 0.7),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/icon.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              decoration: const BoxDecoration(
                gradient: AppColors.neonMixGradient,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 14,
                color: AppColors.bg,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => AppColors.neonMixGradient.createShader(
            Rect.fromLTWH(0, 0, bounds.width, bounds.height),
          ),
          child: const Text(
            'AjayDX',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
