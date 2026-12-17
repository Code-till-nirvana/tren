import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../models/workout.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/tren_tokens.dart';
import 'body_map.dart';
import 'ui_kit.dart';

const kFolderHues = [
  Color(0xFFC8F63B),
  Color(0xFF57A8FF),
  Color(0xFF34D399),
  Color(0xFF38BDF8),
  Color(0xFFFBBF24),
  Color(0xFFA78BFA),
];

Color folderHue(Routine r) =>
    kFolderHues[(r.color >= 0 ? r.color : r.id.codeUnits.fold<int>(0, (a, c) => a + c)) % kFolderHues.length];

double routineFolderHeight(BuildContext context) =>
    math.max(176, 98 + MediaQuery.textScalerOf(context).scale(16) * 1.15 * 2 + 44);

/// Crisp Precision Athletic Protocol Card replacing the legacy folder metaphor.
class RoutineFolder extends StatelessWidget {
  const RoutineFolder({super.key, required this.routine, required this.onMenu, this.lastDone = false});

  final Routine routine;
  final VoidCallback onMenu;
  final bool lastDone;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final r = routine;
    final n = r.exerciseIds.length;
    final hue = folderHue(r);
    final ago = lastDone ? fit.daysSinceDone(r.id) : null;

    return Pressable(
      onTap: () => fit.openRoutine(r.id),
      scale: 0.975,
      child: Container(
        height: routineFolderHeight(context),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: gc.bgRaised,
          borderRadius: BorderRadius.circular(TrenRadius.md),
          border: Border.all(color: gc.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 3.5, color: hue),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            fit.routineTitle(r),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.d(16, weight: FontWeight.w700, color: gc.text, height: 1.15),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Semantics(
                          button: true,
                          label: t.moreOptions,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onMenu,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: gc.bgRaised2,
                                borderRadius: BorderRadius.circular(TrenRadius.xs),
                                border: Border.all(color: gc.border),
                              ),
                              child: Icon(PhosphorIconsBold.dotsThreeVertical, size: 15, color: gc.textSecondary),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            [
                              if (r.group.isNotEmpty && ago == null) r.group,
                              t.exerciseCount(n),
                              if (ago != null) t.lastDoneAgo(ago),
                            ].join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.mono(10.5, weight: FontWeight.w600, color: gc.textSecondary),
                          ),
                        ),
                        if (n > 0 && fit.showMiniBody) ...[
                          const SizedBox(width: 6),
                          MiniBody(sets: fit.routineMuscleSets(r), height: 32),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: n > 0 ? () => fit.startRoutine(r) : () => fit.openRoutine(r.id),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: gc.bgRaised2,
                  border: Border(top: BorderSide(color: gc.border)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(n > 0 ? PhosphorIconsFill.play : PhosphorIconsBold.plus, size: 12, color: gc.ember),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        n > 0 ? titleCase(t.startWorkout) : t.addExercises,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.f(12.5, weight: FontWeight.w700, color: gc.text),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
