import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/tren_tokens.dart';
import 'routine_folder.dart';
import 'ui_kit.dart';

/// Crisp Precision Athletic module card replacing the legacy 3D paper-folder metaphor.
class HomeFolder extends StatelessWidget {
  const HomeFolder({
    super.key,
    required this.title,
    required this.detail,
    required this.peek,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String detail;
  final Widget peek;
  final VoidCallback onTap;
  final Widget? badge;

  static const height = 132.0;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Semantics(
      button: true,
      label: '$title, $detail',
      child: Pressable(
        onTap: onTap,
        scale: 0.96,
        child: Container(
          height: height,
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
          decoration: BoxDecoration(
            color: gc.bgRaised,
            borderRadius: BorderRadius.circular(TrenRadius.md),
            border: Border.all(color: gc.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 40, child: peek),
                  const Spacer(),
                  if (badge != null) badge! else Icon(PhosphorIconsBold.arrowUpRight, size: 14, color: gc.textTertiary),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(title, maxLines: 1, style: AppTheme.d(15.5, weight: FontWeight.w700, color: gc.text)),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(children: [
                    for (final (i, part) in detail.split('☆').indexed) ...[
                      if (i > 0)
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(PhosphorIconsRegular.star, size: 11, color: gc.ember),
                        ),
                      TextSpan(text: part),
                    ],
                  ]),
                  maxLines: 1,
                  style: AppTheme.mono(10.5, weight: FontWeight.w600, color: gc.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoutinesPeek extends StatelessWidget {
  const RoutinesPeek({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final hues = [for (final r in fit.activeRoutines.take(3)) folderHue(r)];
    final colors = hues.isEmpty ? [gc.ember, gc.accent, gc.sage] : hues;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: gc.emberSoft,
            borderRadius: BorderRadius.circular(TrenRadius.xs),
            border: Border.all(color: gc.ember.withValues(alpha: 0.4)),
          ),
          child: Icon(PhosphorIconsBold.listChecks, size: 17, color: gc.ember),
        ),
        const SizedBox(width: 6),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final c in colors.take(3))
              Container(
                width: 10,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 1.5),
                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
              ),
          ],
        ),
      ],
    );
  }
}

class ToolsPeek extends StatelessWidget {
  const ToolsPeek({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: gc.accentSoft,
        borderRadius: BorderRadius.circular(TrenRadius.xs),
        border: Border.all(color: gc.accent.withValues(alpha: 0.4)),
      ),
      child: Icon(PhosphorIconsBold.calculator, size: 17, color: gc.accent),
    );
  }
}

class NotesPeek extends StatelessWidget {
  const NotesPeek({super.key});

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: gc.sageSoft,
        borderRadius: BorderRadius.circular(TrenRadius.xs),
        border: Border.all(color: gc.sage.withValues(alpha: 0.4)),
      ),
      child: Icon(PhosphorIconsBold.notebook, size: 17, color: gc.sage),
    );
  }
}
