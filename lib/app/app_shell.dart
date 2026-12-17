import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
import '../screens/about_screen.dart';
import '../screens/ai_plan_screen.dart';
import '../screens/awards_screen.dart';
import '../screens/compare_screen.dart';
import '../screens/exercise_detail_screen.dart';
import '../screens/exercises_screen.dart';
import '../screens/gym_pass_screen.dart';
import '../screens/history_screen.dart';
import '../screens/home_screen.dart';
import '../screens/measures_screen.dart';
import '../screens/moments_screen.dart';
import '../screens/note_edit_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/places_screen.dart';
import '../screens/plan_import_sheet.dart';
import '../screens/profile_screen.dart';
import '../screens/progress_screen.dart';
import '../screens/recovery_screen.dart';
import '../screens/routine_edit_screen.dart';
import '../screens/routines_screen.dart';
import '../screens/session_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/start_sheet.dart';
import '../screens/sync_security_screen.dart';
import '../screens/timeline_screen.dart';
import '../screens/tool_detail_screen.dart';
import '../screens/tools_screen.dart';
import '../screens/train_screen.dart';
import '../screens/workout_view_screen.dart';
import '../services/device_kind.dart';
import '../services/incoming_share.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/tren_tokens.dart';
import '../widgets/app_background.dart';
import '../widgets/award_celebration.dart';
import '../widgets/dialogs.dart';
import '../widgets/glass.dart';
import '../widgets/liquid_notch.dart';
import '../widgets/rest_glow.dart';
import '../widgets/start_countdown.dart';
import '../widgets/tren_brand_mark.dart';
import '../widgets/ui_kit.dart';
import 'desktop.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _blurTop = {
    'home',
    'progress',
    'session',
    'about',
    'ai-plan',
    'exercise-detail',
    'measures',
    'routines',
    'tools',
    'tools-detail',
  };

  static const _dockHeight = 66.0;
  static const _pillSpace = 62.0;
  static const _firstAwardWait = Duration(milliseconds: 4000);
  static const _nextAwardWait = Duration(milliseconds: 6000);

  String _lastRoute = fit.route;
  int _lastDepth = fit.routeDepth;
  bool _sideways = false;
  bool _forward = true;
  AwardId? _celebrating;
  bool _celebratedOne = false;
  Timer? _awardWait;
  String? _incoming;
  late final AnimationController _collapse;
  bool _collapsed = false;
  int _restTick = fit.restDoneTick;
  final _snap = SnapshotController();
  final _appKey = GlobalKey();
  ui.Image? _blurred;
  bool _blurQueued = false;
  Timer? _blurAgain;

  @override
  void initState() {
    super.initState();
    _collapse = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
    WidgetsBinding.instance.addObserver(this);
    sheetRecede.addListener(_syncBlurSnap);
    fit.addListener(_fitChanged);
    fit.refreshAlarmPermission();
    fit.addListener(_queueCelebration);
    fit.addListener(_offerIncoming);
    fit.addListener(_restOver);
    _queueCelebration();
    IncomingShare.listen(_receive);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final text = await IncomingShare.take();
      if (text != null) _receive(text);
      await fit.readDisplay();
      await _offerLiteMode();
    });
  }

  void _receive(String text) {
    _incoming = text;
    _offerIncoming();
  }

  void _offerIncoming() {
    final text = _incoming;
    if (text == null || !mounted || !fit.onboarded || fit.isSessionActive) return;
    _incoming = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showPlanImportSheet(context, text: text);
    });
  }

  void _restOver() {
    if (fit.restDoneTick == _restTick) return;
    _restTick = fit.restDoneTick;
    final s = fit.session;
    final ex = fit.currentExercise;
    if (!mounted || s == null || ex == null) return;
    final done = ex.sets.where((st) => st.done).length;
    final next = done < ex.sets.length ? t.liveSet(done + 1, ex.sets.length) : t.liveAllDone;
    showNotchToast(
      context,
      t.restOverTitle,
      subtitle: '${t.catalogName(ex.id, ex.name)} · $next',
      icon: PhosphorIconsFill.timer,
      accent: context.gc.sage,
      sound: false,
    );
  }

  Future<void> _offerLiteMode() async {
    if (fit.lowEndAsked || !fit.blurOn || !fit.onboarded) return;
    if (!await DeviceKind.isLowEnd() || !mounted) return;
    fit.markLowEndAsked();
    final off = await askConfirm(
      context,
      title: t.lowEndTitle,
      body: t.lowEndLiteBody,
      cancelLabel: t.lowEndKeep,
      confirmLabel: t.lowEndLiteOn,
    );
    if (off) fit.setPerfLevel('lite');
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final y = n.metrics.pixels;
    final next = y > 44 ? true : (y < 16 ? false : _collapsed);
    if (next != _collapsed) {
      _collapsed = next;
      next ? _collapse.forward() : _collapse.reverse();
    }
    return false;
  }

  void _fitChanged() {
    if (_blurred != null) {
      _blurAgain?.cancel();
      _blurAgain = Timer(Duration(milliseconds: fineEffects ? 160 : 350), _queueBlur);
    }
  }

  void _syncBlurSnap() {
    final p = sheetRecede.value;
    if (p <= 0.001 || !blurEffects) {
      if (_blurred != null) {
        final old = _blurred;
        _blurred = null;
        WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
      }
      return;
    }
    if (_blurred == null) _queueBlur();
  }

  void _queueBlur() {
    if (_blurQueued) return;
    _blurQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _blurQueued = false;
      final box = _appKey.currentContext?.findRenderObject();
      if (!mounted || sheetRecede.value <= 0.001 || !blurEffects || box is! RenderRepaintBoundary || !box.hasSize) {
        edgeBlurRaster.value = null;
        return;
      }
      final scale = fineEffects ? 0.5 : 0.3;
      final ratio = MediaQuery.devicePixelRatioOf(context) * scale;
      if (edgeBlurRaster.value != ratio) {
        edgeBlurRaster.value = ratio;
        _blurQueued = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _blurQueued = false;
          _queueBlur();
        });
        WidgetsBinding.instance.scheduleFrame();
        return;
      }
      try {
        final small = box.toImageSync(pixelRatio: ratio);
        final sigma = 2 * ratio;
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawImage(
          small,
          Offset.zero,
          Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.mirror),
        );
        final soft = recorder.endRecording().toImageSync(small.width, small.height);
        small.dispose();
        final old = _blurred;
        setState(() => _blurred = soft);
        old?.dispose();
      } catch (_) {
      } finally {
        edgeBlurRaster.value = null;
      }
    });
  }

  @override
  void dispose() {
    sheetRecede.removeListener(_syncBlurSnap);
    _blurAgain?.cancel();
    _blurred?.dispose();
    fit.removeListener(_fitChanged);
    _snap.dispose();
    _collapse.dispose();
    fit.removeListener(_restOver);
    fit.removeListener(_offerIncoming);
    fit.removeListener(_queueCelebration);
    _awardWait?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _queueCelebration() {
    if (fit.nextCelebration == null) {
      _celebratedOne = false;
      return;
    }
    if (_celebrating != null || _awardWait != null || fit.route == 'session') return;
    _awardWait = Timer(_celebratedOne ? _nextAwardWait : _firstAwardWait, () {
      _awardWait = null;
      final next = fit.nextCelebration;
      if (!mounted || next == null || fit.route == 'session') return;
      setState(() => _celebrating = next);
    });
  }

  void _closeCelebration() {
    setState(() => _celebrating = null);
    _celebratedOne = true;
    fit.celebrationShown();
  }

  @override
  void didChangePlatformBrightness() => fit.systemBrightnessChanged();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      fit.persistNow();
    }
    if (state == AppLifecycleState.resumed) {
      fit.refreshAlarmPermission();
      fit.syncRest();
      fit.refreshWidgets();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: fit,
      builder: (context, _) {
        if (!fit.onboarded) {
          return const OnboardingScreen();
        }
        final wide = DesktopScope.wideFor(MediaQuery.sizeOf(context).width);
        final parked = fit.sessionParked && fit.showNav && !wide;
        final bottomPad = MediaQuery.viewInsetsOf(context).bottom > 0
            ? 0.0
            : MediaQuery.viewPaddingOf(context).bottom + (fit.showNav && !wide ? _dockHeight : 0) + (parked ? _pillSpace : 0);

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            if (fit.isSessionActive && fit.sessionLocked) {
              HapticFeedback.mediumImpact();
              return;
            }
            if (fit.isSessionActive) {
              if (await _confirmDiscard(context)) fit.discardSession();
              return;
            }
            if (fit.isSessionComplete) {
              fit.saveAndExit();
              return;
            }
            if (!fit.handleBack()) await SystemNavigator.pop();
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: fit.dark ? _overlayDark : _overlayLight,
            child: ColoredBox(
              color: fit.dark ? TrenPrimitives.slate950 : TrenPrimitives.slate200,
              child: ValueListenableBuilder<double>(
                valueListenable: sheetRecede,
                child: RepaintBoundary(
                  key: _appKey,
                  child: BackdropGroup(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: SnapshotWidget(
                            controller: _snap,
                            mode: SnapshotMode.permissive,
                            autoresize: true,
                            child: Stack(children: [
                              Positioned.fill(child: ColoredBox(color: context.gc.bg)),
                              Positioned.fill(
                                child: AppBackground(
                                  pattern: fit.bgPattern,
                                  photo: fit.bgPhotoPath,
                                  dim: fit.bgDim,
                                ),
                              ),
                              Scaffold(
                                backgroundColor: Colors.transparent,
                                body: Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    start: wide ? DesktopScope.sidebarWidth : 0,
                                    bottom: bottomPad,
                                  ),
                                  child: DesktopScope(
                                    wide: wide,
                                    child: NotificationListener<ScrollNotification>(
                                      onNotification: _onScroll,
                                      child: RepaintBoundary(child: _animatedScreen()),
                                    ),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                        ),
                        if (wide)
                          const PositionedDirectional(
                            start: 16,
                            top: 16,
                            bottom: 16,
                            width: DesktopScope.sidebarWidth - 32,
                            child: Material(type: MaterialType.transparency, child: _Sidebar()),
                          ),
                        PositionedDirectional(
                          start: wide ? DesktopScope.sidebarWidth : 0,
                          end: 0,
                          top: 0,
                          child: _blurTop.contains(fit.route)
                              ? _CollapsedBar(progress: _collapse, title: _compactTitle())
                              : const SizedBox.shrink(),
                        ),
                        if (fit.showNav && !wide && MediaQuery.viewInsetsOf(context).bottom < 60) ...[
                          if (parked)
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: _dockHeight + 10 + MediaQuery.viewPaddingOf(context).bottom,
                              child: const _ParkedBanner(),
                            ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: RepaintBoundary(
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: _TrenDockBar(height: _dockHeight),
                              ),
                            ),
                          ),
                        ],
                        if (fit.countdownUntil != null && fit.session != null)
                          Positioned.fill(
                            child: StartCountdown(key: ValueKey(fit.countdownUntil), until: fit.countdownUntil!),
                          ),
                        if (fit.route != 'session' && _celebrating != null)
                          Positioned.fill(
                            child: AwardCelebration(
                              key: ValueKey(_celebrating),
                              id: _celebrating!,
                              onClose: _closeCelebration,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                builder: (context, p, app) => Stack(fit: StackFit.expand, children: [
                  Transform.scale(
                    scale: 1 - 0.06 * p,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24 * p),
                      clipBehavior: p > 0.001 ? Clip.antiAlias : Clip.none,
                      child: Stack(children: [
                        app!,
                        if (_blurred != null && blurEffects && p > 0.01)
                          Positioned.fill(
                            child: IgnorePointer(child: CustomPaint(painter: _SoftCopy(_blurred!, p))),
                          ),
                        if (p > 0.01)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24 * p),
                                  border: Border.all(color: context.gc.border.withValues(alpha: p), width: 1.2),
                                ),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                  if (p > 0.001)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _Corners(
                          scale: 1 - 0.06 * p,
                          radius: 24 * p,
                          color: fit.dark ? TrenPrimitives.slate950 : TrenPrimitives.slate200,
                        ),
                      ),
                    ),
                  if (fit.restGlow) Positioned.fill(child: RestGlow(tick: fit.restDoneTick)),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<bool> _confirmDiscard(BuildContext context) => askConfirm(
        context,
        title: t.discardTitle,
        body: t.discardBody,
        cancelLabel: t.keepTraining,
        confirmLabel: t.discard,
      );

  Widget _animatedScreen() {
    final route = fit.route;
    if (route != _lastRoute) {
      _collapsed = false;
      _collapse.value = 0;
      final from = _TrenDockBar._routes.indexOf(_lastRoute);
      final to = _TrenDockBar._routes.indexOf(route);
      _sideways = from >= 0 && to >= 0;
      _forward = _sideways ? to > from : fit.routeDepth >= _lastDepth;
      _lastRoute = route;
      _lastDepth = fit.routeDepth;
    }
    final sideways = _sideways;
    final dir = _forward ? 1.0 : -1.0;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 360),
      switchInCurve: const Interval(0.3, 1, curve: Curves.easeOutCubic),
      switchOutCurve: const Interval(0.7, 1, curve: Curves.easeInCubic),
      transitionBuilder: (child, animation) {
        final incoming = (child.key as ValueKey?)?.value == fit.route;
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (_, inner) {
            final v = animation.value.clamp(0.0, 1.0);
            final away = 1 - v;
            final shift = sideways
                ? Offset((incoming ? 24 : -16) * dir * away, 0)
                : Offset(0, incoming ? 18 * dir * away : -6 * dir * away);
            return Opacity(
              opacity: v,
              child: Transform.translate(
                offset: shift,
                child: RepaintBoundary(child: inner),
              ),
            );
          },
        );
      },
      layoutBuilder: (currentChild, previousChildren) => Stack(
        children: <Widget>[
          for (final c in previousChildren) Positioned.fill(key: c.key, child: c),
          if (currentChild != null) Positioned.fill(key: currentChild.key, child: currentChild),
        ],
      ),
      child: KeyedSubtree(key: ValueKey(fit.route), child: _DesktopPage(route: fit.route, child: _screen())),
    );
  }

  String? _compactTitle() => switch (fit.route) {
        'home' => t.longDate(DateTime.now()),
        'progress' => t.progress,
        'exercises' => t.exercises,
        'preferences' => t.settings,
        'routines' => t.routines,
        'tools' => t.tools,
        'measures' => t.measures,
        'awards' => t.awardsTitle,
        'about' => t.about,
        'recovery' => t.recoveryTitle,
        _ when fit.route.startsWith('preferences/') => SettingsScreen.sectionTitleOf(fit.route.substring(12)),
        _ => null,
      };

  Widget _screen() {
    switch (fit.route) {
      case 'progress':
        return ProgressScreen();
      case 'train':
        return TrainScreen();
      case 'session':
        return SessionScreen();
      case 'exercises':
        return ExercisesScreen();
      case 'exercise-detail':
        return ExerciseDetailScreen();
      case 'tools':
        return ToolsScreen();
      case 'tools-detail':
        return ToolDetailScreen();
      case 'settings':
        return ProfileScreen();
      case 'preferences':
        return SettingsScreen();
      case 'moments':
        return MomentsScreen();
      case 'awards':
        return AwardsScreen();
      case 'passes':
        return GymPassScreen();
      case 'about':
        return AboutScreen();
      case 'sync-security':
        return const SyncSecurityScreen();
      case 'routines':
        return RoutinesScreen();
      case 'ai-plan':
        return AiPlanScreen();
      case 'routine-edit':
        return RoutineEditScreen(key: ValueKey(fit.activeRoutineId));
      case 'measures':
        return MeasuresScreen();
      case 'places':
        return PlacesScreen();
      case 'timeline':
        return TimelineScreen();
      case 'compare':
        return CompareScreen();
      case 'notes':
        return NotesScreen();
      case 'history':
        return HistoryScreen();
      case 'workout':
        return const WorkoutViewScreen();
      case 'recovery':
        return RecoveryScreen();
      case 'note-edit':
        return NoteEditScreen(key: ValueKey(fit.editingNoteId ?? 'new'));
      case 'home':
      default:
        if (fit.route.startsWith('preferences/')) {
          return SettingsScreen(key: ValueKey(fit.route), section: fit.route.substring(12));
        }
        return HomeScreen();
    }
  }
}

const _overlayBase = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
  systemStatusBarContrastEnforced: false,
);

final _overlayDark = _overlayBase.copyWith(
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarIconBrightness: Brightness.light,
);

final _overlayLight = _overlayBase.copyWith(
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.dark,
);

class _CollapsedBar extends StatelessWidget {
  const _CollapsedBar({required this.progress, required this.title});

  final Animation<double> progress;
  final String? title;

  static const _ease = Cubic(0.22, 1, 0.36, 1);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    final gc = context.gc;
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final p = _ease.transform(progress.value.clamp(0.0, 1.0));
        if (p <= 0.001) return const SizedBox.shrink();
        return IgnorePointer(
          child: Opacity(
            opacity: p,
            child: Container(
              height: top + 52,
              padding: EdgeInsets.fromLTRB(68, top + 12, 68, 10),
              decoration: BoxDecoration(
                color: gc.navBg,
                border: Border(bottom: BorderSide(color: gc.border)),
              ),
              alignment: Alignment.center,
              child: title == null
                  ? const SizedBox.shrink()
                  : Text(
                      titleCase(title!),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.d(15.5, weight: FontWeight.w700, color: gc.text)
                          .copyWith(decoration: TextDecoration.none),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _ParkedBanner extends StatelessWidget {
  const _ParkedBanner();

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final ex = fit.currentExercise;
    return Pressable(
      onTap: fit.stepBackIntoSession,
      scale: 0.98,
      child: Semantics(
        button: true,
        label: t.resumeWorkout,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          decoration: BoxDecoration(
            color: gc.bgRaised,
            borderRadius: BorderRadius.circular(TrenRadius.md),
            border: Border.all(color: gc.ember.withValues(alpha: 0.6)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: gc.ember, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.paused.toUpperCase(),
                      style: AppTheme.mono(9.5, weight: FontWeight.w700, color: gc.ember, letterSpacing: 1.3),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      ex == null ? '' : t.catalogName(ex.id, ex.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.f(13.5, weight: FontWeight.w700, color: gc.text),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ValueListenableBuilder<int>(
                valueListenable: fit.clock,
                builder: (_, _, _) => Text(
                  fit.elapsedLabel,
                  style: AppTheme.mono(13, weight: FontWeight.w700, color: gc.textSecondary),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: gc.ember,
                  borderRadius: BorderRadius.circular(TrenRadius.xs),
                ),
                child: Icon(PhosphorIconsFill.play, size: 15, color: gc.onEmber),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

void playWorkout(BuildContext context) {
  if (fit.sessionParked) {
    fit.stepBackIntoSession();
    return;
  }
  final planned = fit.todayRoutine;
  if (planned != null && planned.exerciseIds.isNotEmpty) {
    fit.startRoutine(planned);
    return;
  }
  showStartSheet(context);
}

/// Edge-docked Precision Athletic Command Bar replacing the old floating pill navigation.
class _TrenDockBar extends StatelessWidget {
  const _TrenDockBar({required this.height});

  final double height;
  static const _routes = ['home', 'progress', 'exercises', 'settings'];

  int get _selectedIndex {
    final i = _routes.indexOf(fit.route);
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final idx = _selectedIndex;

    return Container(
      height: height + bottom,
      padding: EdgeInsets.only(bottom: bottom, left: 6, right: 6),
      decoration: BoxDecoration(
        color: gc.navBg,
        border: Border(top: BorderSide(color: gc.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DockTab(
            label: titleCase(t.home),
            semanticLabel: t.home,
            icon: PhosphorIconsRegular.squaresFour,
            iconFill: PhosphorIconsFill.squaresFour,
            selected: idx == 0,
            onTap: fit.goHome,
          ),
          _DockTab(
            label: titleCase(t.progress),
            semanticLabel: t.progress,
            icon: PhosphorIconsRegular.chartBar,
            iconFill: PhosphorIconsFill.chartBar,
            selected: idx == 1,
            onTap: fit.goProgress,
          ),
          _DockTrainButton(
            onTap: () => playWorkout(context),
            onLongPress: () => showStartSheet(context),
          ),
          _DockTab(
            label: titleCase(t.exercises),
            semanticLabel: t.exercises,
            icon: PhosphorIconsRegular.barbell,
            iconFill: PhosphorIconsFill.barbell,
            selected: idx == 2,
            onTap: fit.goExercises,
          ),
          _DockTab(
            label: titleCase(t.profile),
            semanticLabel: t.profile.toUpperCase(),
            icon: PhosphorIconsRegular.user,
            iconFill: PhosphorIconsFill.user,
            selected: idx == 3,
            onTap: fit.goSettings,
          ),
        ],
      ),
    );
  }
}

class _DockTab extends StatelessWidget {
  const _DockTab({
    required this.label,
    required this.semanticLabel,
    required this.icon,
    required this.iconFill,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final IconData icon;
  final IconData iconFill;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        excludeSemantics: true,
        label: semanticLabel,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!selected) HapticFeedback.selectionClick();
            onTap();
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: TrenMotion.fast,
                curve: TrenMotion.easeOut,
                width: selected ? 26 : 0,
                height: 2.5,
                margin: const EdgeInsets.only(bottom: 5),
                decoration: BoxDecoration(
                  color: selected ? gc.ember : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Icon(
                selected ? iconFill : icon,
                size: 21,
                color: selected ? gc.ember : gc.textSecondary,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.f(
                  10.5,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? gc.text : gc.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockTrainButton extends StatelessWidget {
  const _DockTrainButton({required this.onTap, required this.onLongPress});

  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Expanded(
      child: Center(
        child: Pressable(
          onTap: onTap,
          onLongPress: onLongPress,
          scale: 0.92,
          child: Semantics(
            button: true,
            label: t.startWorkout,
            child: Container(
              width: 54,
              height: 44,
              decoration: BoxDecoration(
                color: gc.ember,
                borderRadius: BorderRadius.circular(TrenRadius.sm),
                boxShadow: [
                  BoxShadow(color: gc.emberShadow, blurRadius: 14, offset: const Offset(0, 4)),
                ],
              ),
              child: Icon(PhosphorIconsFill.play, size: 20, color: gc.onEmber),
            ),
          ),
        ),
      ),
    );
  }
}

class _Corners extends CustomPainter {
  const _Corners({required this.scale, required this.radius, required this.color});

  final double scale;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final page = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * scale,
      height: size.height * scale,
    );
    final r = radius * scale;
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(1))
      ..addRRect(RRect.fromRectAndRadius(page.deflate(0.5), Radius.circular(r)));
    canvas.drawPath(path, Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(_Corners old) => old.scale != scale || old.radius != radius || old.color != color;
}

class _SoftCopy extends CustomPainter {
  const _SoftCopy(this.image, this.amount);

  final ui.Image image;
  final double amount;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & size,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, amount.clamp(0.0, 1.0)),
    );
  }

  @override
  bool shouldRepaint(_SoftCopy old) => old.image != image || old.amount != amount;
}

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  static const _main = [
    ('home', PhosphorIconsRegular.squaresFour, PhosphorIconsFill.squaresFour),
    ('progress', PhosphorIconsRegular.chartBar, PhosphorIconsFill.chartBar),
    ('exercises', PhosphorIconsRegular.barbell, PhosphorIconsFill.barbell),
    ('settings', PhosphorIconsRegular.user, PhosphorIconsFill.user),
  ];

  String _label(String id) => switch (id) {
        'home' => sentenceCase(t.home),
        'progress' => titleCase(t.progress),
        'exercises' => titleCase(t.exercises),
        'settings' => sentenceCase(t.profile),
        'routines' => titleCase(t.routines),
        'notes' => titleCase(t.journal),
        'tools' => titleCase(t.tools),
        'recovery' => sentenceCase(t.recoveryTitle),
        _ => titleCase(t.settings),
      };

  void _go(String id) {
    switch (id) {
      case 'home':
        fit.goHome();
      case 'progress':
        fit.goProgress();
      case 'exercises':
        fit.goExercises();
      case 'settings':
        fit.goSettings();
      case 'routines':
        fit.goHome();
        fit.goRoutines();
      case 'notes':
        fit.goHome();
        fit.goNotes(all: true);
      case 'tools':
        fit.goHome();
        fit.goTools();
      case 'recovery':
        fit.goHome();
        fit.goRecovery();
      default:
        fit.goSettings();
        fit.goPreferences();
    }
  }

  String get _active {
    final r = fit.route;
    if (r.startsWith('preferences')) return 'preferences';
    if (r == 'routine-edit' || r == 'ai-plan') return 'routines';
    if (r == 'note-edit') return 'notes';
    if (r == 'tools-detail') return 'tools';
    if (r == 'exercise-detail') return 'exercises';
    if (const ['history', 'workout', 'measures', 'timeline', 'compare', 'health'].contains(r)) return 'progress';
    if (const ['awards', 'moments', 'passes', 'about', 'places'].contains(r)) return 'settings';
    return r;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: fit, builder: (context, _) => _panel(context));

  Widget _panel(BuildContext context) {
    final gc = context.gc;
    final active = _active;
    final live = fit.isSessionActive;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
      decoration: BoxDecoration(
        color: gc.bgRaised,
        borderRadius: BorderRadius.circular(TrenRadius.lg),
        border: Border.all(color: gc.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4),
          child: Row(children: [
            const TrenBrandMark(size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TREN',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.d(18, weight: FontWeight.w700, color: gc.text, letterSpacing: 0.6),
                  ),
                  Text(
                    t.brandTagline,
                    maxLines: 1,
                    style: AppTheme.mono(9, weight: FontWeight.w700, color: gc.accent, letterSpacing: 1.4),
                  ),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        _StartButton(live: live),
        const SizedBox(height: 18),
        for (final (id, icon, fill) in _main) ...[
          _SideItem(
            label: _label(id),
            icon: icon,
            iconFill: fill,
            selected: active == id,
            onTap: () => _go(id),
          ),
          const SizedBox(height: 4),
        ],
        const SizedBox(height: 14),
        Divider(color: gc.border, height: 1),
        const SizedBox(height: 14),
        for (final (id, icon, fill) in [
          ('routines', PhosphorIconsRegular.listChecks, PhosphorIconsFill.listChecks),
          ('notes', PhosphorIconsRegular.notebook, PhosphorIconsFill.notebook),
          ('tools', PhosphorIconsRegular.calculator, PhosphorIconsFill.calculator),
          if (fit.recoveryOn) ('recovery', PhosphorIconsRegular.thermometerSimple, PhosphorIconsFill.thermometerSimple),
        ]) ...[
          _SideItem(
            label: _label(id),
            icon: icon,
            iconFill: fill,
            selected: active == id,
            small: true,
            onTap: () => _go(id),
          ),
          const SizedBox(height: 2),
        ],
        const Spacer(),
        _SideItem(
          label: _label('preferences'),
          icon: PhosphorIconsRegular.gearSix,
          iconFill: PhosphorIconsFill.gearSix,
          selected: active == 'preferences',
          small: true,
          onTap: () => _go('preferences'),
        ),
        const SizedBox(height: 6),
      ]),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.live});

  final bool live;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return Pressable(
      onTap: () => live ? fit.stepBackIntoSession() : playWorkout(context),
      scale: 0.97,
      child: Semantics(
        button: true,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: gc.ember,
            borderRadius: BorderRadius.circular(TrenRadius.sm),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(PhosphorIconsFill.play, size: 15, color: gc.onEmber),
            const SizedBox(width: 9),
            Flexible(
              child: FitText(
                live ? t.keepTraining : sentenceCase(t.startWorkout),
                style: AppTheme.d(14.5, weight: FontWeight.w700, color: gc.onEmber),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SideItem extends StatefulWidget {
  const _SideItem({
    required this.label,
    required this.icon,
    required this.iconFill,
    required this.selected,
    required this.onTap,
    this.small = false,
  });

  final String label;
  final IconData icon;
  final IconData iconFill;
  final bool selected;
  final bool small;
  final VoidCallback onTap;

  @override
  State<_SideItem> createState() => _SideItemState();
}

class _SideItemState extends State<_SideItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    final on = widget.selected;
    final h = widget.small ? 40.0 : 44.0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Semantics(
        button: true,
        selected: on,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: TrenMotion.fast,
            curve: TrenMotion.easeOut,
            height: h,
            padding: const EdgeInsetsDirectional.only(start: 10, end: 10),
            decoration: BoxDecoration(
              color: on ? gc.bgRaised2 : (_hover ? gc.bgRaised2.withValues(alpha: 0.5) : Colors.transparent),
              borderRadius: BorderRadius.circular(TrenRadius.sm),
              border: Border.all(color: on ? gc.border : Colors.transparent),
            ),
            child: Row(children: [
              Container(
                width: 3,
                height: on ? 16 : 0,
                margin: const EdgeInsetsDirectional.only(end: 8),
                decoration: BoxDecoration(
                  color: on ? gc.ember : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Icon(
                on ? widget.iconFill : widget.icon,
                size: widget.small ? 17 : 19,
                color: on ? gc.ember : gc.textSecondary,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.f(
                    widget.small ? 13 : 14,
                    weight: on ? FontWeight.w700 : FontWeight.w600,
                    color: on ? gc.text : gc.textSecondary,
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _DesktopPage extends StatelessWidget {
  const _DesktopPage({required this.route, required this.child});

  final String route;
  final Widget child;

  static const _sheets = {'history', 'awards'};

  static const _flow = {
    'home',
    'progress',
    'settings',
    'tools',
    'preferences',
    'notes',
    'routines',
    'exercises',
    'history',
    'workout',
    'awards',
    'exercise-detail',
    'recovery',
  };

  @override
  Widget build(BuildContext context) {
    if (!DesktopScope.of(context)) return child;
    final max = _flow.contains(route) ? DesktopScope.flowWidth : DesktopScope.readingWidth;
    return LayoutBuilder(builder: (context, box) {
      final inset = _sheets.contains(route) ? 24.0 : 0.0;
      final width = (box.maxWidth - inset * 2) < max ? box.maxWidth - inset * 2 : max;
      final media = MediaQuery.of(context);
      return Center(
        child: SizedBox(
          width: width,
          height: box.maxHeight,
          child: MediaQuery(
            data: media.copyWith(size: Size(width, media.size.height)),
            child: child,
          ),
        ),
      );
    });
  }
}
