import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/tren_app.dart';
import 'services/alarm_store.dart';
import 'services/home_widget_bridge.dart';
import 'services/live_workout.dart';
import 'services/local_store.dart';
import 'services/media_store.dart';
import 'services/nfc_tags.dart';
import 'services/graphics_mode.dart';
import 'services/rest_alarm.dart';
import 'services/screen_awake.dart';
import 'state/fit_state.dart';
import 'services/quick_tiles.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    systemStatusBarContrastEnforced: false,
  ));

  await Store.instance.init();
  GraphicsMode.load();
  fit.loadFromStore();
  await initializeDateFormatting(fit.locale.toLanguageTag());

  fit.addListener(_sessionSideEffects);
  _sessionSideEffects();
  fit.onWidgetsShouldUpdate = HomeWidgetBridge.update;

  runApp(const TrenApp());

  GraphicsMode.watchFirstFrame();
  unawaited(_initBackgroundServices());
}

Future<void> _initBackgroundServices() async {
  await Future.wait([
    initializeDateFormatting(),
    MediaStore.init(),
    AlarmStore.init(),
    RestAlarm.instance.init(),
  ]);
  NfcTags.load();
  fit.syncPhotoReminder();
  fit.syncMeasureReminder();
  fit.syncTrainReminder();
  unawaited(QuickTiles.init());
  HomeWidgetBridge.update();
}

void _sessionSideEffects() {
  LiveWorkout.sync();
  final live = fit.isSessionActive && fit.session?.manual == false;
  ScreenAwake.keepOn(fit.keepScreenOn && live);
}
