import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app_localizations.dart';
import 'catalog_es.dart';
import 'catalog_it.dart';
import 'catalog_pt.dart';
import 'catalog_zh.dart';

export 'app_localizations.dart';

final Map<String, String> _decimalSeparators = {};

String get decimalSeparator => _decimalSeparators.putIfAbsent(intlLocale, () {
      final sep = NumberFormat.decimalPattern(intlLocale).symbols.DECIMAL_SEP;
      return sep == '٫' ? '.' : sep;
    });

String decimalText(String s) => s.replaceFirst('.', decimalSeparator);

const Set<String> kRtlLanguages = {'ar', 'fa', 'ur'};

bool get isRtlLanguage => kRtlLanguages.contains(appLanguage);

String ltr(String s) => isRtlLanguage ? '\u2066$s\u2069' : s;

final _grouped = <String, NumberFormat>{};

String groupedInt(int n) {
  final locale = appLanguage == 'fa' || appLanguage == 'bn' ? 'en' : intlLocale;
  return (_grouped[locale] ??= NumberFormat.decimalPattern(locale)).format(n);
}

const Map<String, Map<String, String>> _catalogNames = {'es': kExerciseNameEs, 'it': kExerciseNameIt, 'pt': kExerciseNamePt, 'zh': kExerciseNameZh};
const Map<String, Map<String, List<String>>> _catalogSteps = {'es': kExerciseStepsEs, 'it': kExerciseStepsIt, 'pt': kExerciseStepsPt, 'zh': kExerciseStepsZh};

String appLanguage = 'en';
AppLocalizations t = lookupAppLocalizations(const Locale('en'));

String _codeOf(Locale l) => l.scriptCode == null ? l.languageCode : '${l.languageCode}_${l.scriptCode}';

List<String> get appLanguages => AppLocalizations.supportedLocales.map(_codeOf).toList();

Locale localeOf(String code) {
  final parts = code.split('_');
  return parts.length > 1
      ? Locale.fromSubtags(languageCode: parts.first, scriptCode: parts[1])
      : Locale(code);
}

String languageNameOf(String code) => lookupAppLocalizations(localeOf(code)).languageName;

String get intlLocale => appLanguage == 'zh_Hant' ? 'zh_TW' : appLanguage;

String resolveLanguage(String code) {
  if (appLanguages.contains(code)) return code;
  final parts = code.toLowerCase().split(RegExp('[-_]'));
  final base = parts.first;
  if (base == 'zh' && parts.skip(1).any(const {'hant', 'tw', 'hk', 'mo'}.contains)) return 'zh_Hant';
  return appLanguages.contains(base) ? base : 'en';
}

void setAppLanguage(String code) {
  appLanguage = resolveLanguage(code);
  t = lookupAppLocalizations(localeOf(appLanguage));
  Intl.defaultLocale = intlLocale;
}

bool _dateSymbolsReady = false;

DateFormat _dates(DateFormat Function(String locale) build) {
  if (!_dateSymbolsReady) {
    initializeDateFormatting();
    _dateSymbolsReady = true;
  }
  return build(intlLocale);
}

extension GymL10n on AppLocalizations {
  String finishHeadline({required int prs, required int streak, required bool goalHit}) {
    if (prs > 0) return finishHeadlinePr;
    if (goalHit) return finishHeadlineGoal;
    if (streak >= 3) return finishHeadlineStreak;
    return finishHeadlineDefault;
  }

  String finishBody({required int prs, required int streak, required bool goalHit}) {
    if (prs > 0) return finishBodyPr(prs);
    if (goalHit) return finishBodyGoal;
    if (streak >= 3) return finishBodyStreak(streak);
    return finishBodyDefault;
  }

  String vsLastMonth(int pct) => vsLastMonthLabel('${pct >= 0 ? '+' : ''}$pct');

  String levelStreak(int level, int streak) => levelStreakLabel(level, streakDays(streak));

  String toolName(String id) => switch (id) {
        'rm' => toolNameRm,
        'bmi' => toolNameBmi,
        'cal' => toolNameCal,
        'bf' => toolNameBf,
        'plate' => toolNamePlate,
        'rpe' => toolNameRpe,
        'dots' => toolNameDots,
        'wilks' => toolNameWilks,
        'ffmi' => toolNameFfmi,
        _ => toolNameWarmup,
      };

  String toolTitle(String id) => switch (id) {
        'rm' => toolTitleRm,
        'bmi' => toolTitleBmi,
        'cal' => toolTitleCal,
        'bf' => toolTitleBf,
        'plate' => toolTitlePlate,
        'rpe' => toolTitleRpe,
        'dots' => toolTitleDots,
        'wilks' => toolTitleWilks,
        'ffmi' => toolTitleFfmi,
        _ => toolTitleWarmup,
      };

  String toolResultHint(String id) => switch (id) {
        'rm' => toolHintRm,
        'cal' => toolHintCal,
        'bf' => toolHintBf,
        'plate' => toolHintPlate,
        _ => toolHintWarmup,
      };

  String templateBlurb(String id) => switch (id) {
        'fullbody' => tplFullbody,
        'ppl' => tplPpl,
        'arnold' => tplArnold,
        'upperlower' => tplUpperlower,
        'abcd' => tplAbcd,
        'abcde' => tplAbcde,
        'stronglifts' => tplStronglifts,
        'startingstrength' => tplStartingstrength,
        'rr' => tplRr,
        _ => tplHome,
      };

  String toolDesc(String id) => switch (id) {
        'rm' => toolDescRm,
        'bmi' => toolDescBmi,
        'cal' => toolDescCal,
        'bf' => toolDescBf,
        'plate' => toolDescPlate,
        'rpe' => toolDescRpe,
        'dots' => toolDescDots,
        'wilks' => toolDescWilks,
        'ffmi' => toolDescFfmi,
        _ => toolDescWarmup,
      };

  String dotsLevelName(int level) => switch (level) {
        0 => dotsLevel0,
        1 => dotsLevel1,
        2 => dotsLevel2,
        3 => dotsLevel3,
        _ => dotsLevel4,
      };

  String ffmiLevelName(int level) => switch (level) {
        0 => ffmiLevel0,
        1 => ffmiLevel1,
        2 => ffmiLevel2,
        3 => ffmiLevel3,
        _ => ffmiLevel4,
      };

  String bmiCategory(String key) => switch (key) {
        'Underweight' => bmiUnderweight,
        'Normal' => bmiNormal,
        'Overweight' => bmiOverweight,
        _ => bmiObese,
      };

  String activityName(String key) => switch (key) {
        'Sedentary' => actSedentary,
        'Light' => actLight,
        'Active' => actActive,
        _ => actModerate,
      };

  String muscle(String id) => switch (id) {
        'chest' => muscleChest,
        'back' => muscleBack,
        'lowerback' => muscleLowerBack,
        'shoulders' => muscleShoulders,
        'biceps' => muscleBiceps,
        'triceps' => muscleTriceps,
        'forearm' => muscleForearm,
        'trapezius' => muscleTrapezius,
        'abdomen' => muscleAbdomen,
        'obliques' => muscleObliques,
        'quads' => muscleQuads,
        'hamstrings' => muscleHamstrings,
        'glutes' => muscleGlutes,
        'calves' => muscleCalves,
        _ => id,
      };

  String poseName(String pose) => switch (pose) {
        'front' => poseFront,
        'side' => poseSide,
        _ => poseBack,
      };

  String placePresetName(String preset) => switch (preset) {
        'gym' => placeGym,
        'home' => placeHome,
        _ => placeOutdoors,
      };

  String photoInterval(int days) => days <= 0 ? photoEveryOff : photoEveryDays(days);

  String measureName(String key) => switch (key) {
        'neck' => measureNeck,
        'shoulders' => measureShoulders,
        'chest' => measureChest,
        'arm' => measureArm,
        'forearm' => measureForearm,
        'waist' => measureWaist,
        'abdomen' => measureAbdomen,
        'bp' => measureBp,
        'hips' => measureHips,
        'thigh' => measureThigh,
        'calf' => measureCalf,
        _ => measureBodyfat,
      };

  String muscleGroupName(String key) => switch (key) {
        'Chest' => mgChest,
        'Back' => mgBack,
        'Legs' => mgLegs,
        'Shoulders' => mgShoulders,
        'Arms' => mgArms,
        'Core' => mgCore,
        _ => key,
      };

  String equipment(String id) => switch (id) {
        'Barbell' => equipBarbell,
        'Dumbbell' => equipDumbbell,
        'Cable' => equipCable,
        'Machine' => equipMachine,
        'Bodyweight' => equipBodyweight,
        'Weighted' => equipWeighted,
        'Band' => equipBand,
        'Kettlebell' => equipKettlebell,
        'Rings' => equipRings,
        'Other' => equipOther,
        _ => id.isEmpty ? equipOther : id,
      };

  String exerciseKind(String id) => switch (id) {
        'calisthenics' => kindCalisthenics,
        'cardio' => kindCardio,
        'stretch' => kindStretch,
        'sport' => kindSport,
        _ => kindStrength,
      };

  String difficulty(String id) => switch (id) {
        'Beginner' => diffBeginner,
        'Advanced' => diffAdvanced,
        _ => diffIntermediate,
      };

  String weekday(int w) =>
      _capitalize(_dates(DateFormat.EEEE).format(DateTime(2024, 1, w)));

  String weekdayInline(int w) => _dates(DateFormat.EEEE).format(DateTime(2024, 1, w));

  String weekdayShort(int w) =>
      _capitalize(_dates(DateFormat.E).format(DateTime(2024, 1, w)));

  String weekdayInitial(int w) =>
      _dates((l) => DateFormat('', l)).dateSymbols.NARROWWEEKDAYS[w % 7];

  String monthInitial(int m) =>
      _dates((l) => DateFormat('', l)).dateSymbols.NARROWMONTHS[m - 1];

  String monthShort(int m) =>
      _capitalize(_dates(DateFormat.MMM).format(DateTime(2024, m)).replaceAll('.', ''));

  String monthInline(int m) => _dates(DateFormat.MMMM).format(DateTime(2024, m));

  String monthName(int m) =>
      _capitalize(_dates(DateFormat.MMMM).format(DateTime(2024, m)));

  String monthYear(DateTime d) => _capitalize(_dates(DateFormat.yMMMM).format(d));

  String fullDate(DateTime d) => '${weekday(d.weekday)}, ${shortDateYear(d)}';

  String longDate(DateTime d) => '${weekday(d.weekday)}, ${shortDate(d)}';

  String shortDate(DateTime d) => _dates(DateFormat.MMMd).format(d);

  String clockTime(DateTime d) => _dates(DateFormat.Hm).format(d);

  String shortDateYear(DateTime d) => _dates(DateFormat.yMMMd).format(d);

  String shortMonthYear(DateTime d) => _dates(DateFormat.yMMM).format(d);

  String catalogName(String id, String fallback) => _catalogNames[appLanguage]?[id] ?? fallback;

  List<String> catalogSteps(String id, List<String> fallback) =>
      _catalogSteps[appLanguage]?[id] ?? fallback;

  bool get _es => appLanguage == 'es';

  String get brandTagline => _es ? 'SO ATLÉTICO' : 'ATHLETIC OS';
  String get cloudAndEncryption => _es ? 'Nube y cifrado' : 'Cloud & Encryption';
  String get cloudSyncVault => _es ? 'Nube y bóveda E2EE' : 'Cloud Sync & E2EE Vault';
  String get cloudVaultRow => _es ? 'Sincronización cifrada' : 'Encrypted Sync & Vault';
  String get cloudGoogleEmail => _es ? 'Acceso con Google o correo' : 'Google & Email Sign-In';
  String get cloudRecoveryKeyLabel => _es ? 'Clave de recuperación (Argon2id)' : 'Recovery Key (Argon2id)';
  String get cloudCreateAccountCaps => _es ? 'CREAR CUENTA TREN' : 'CREATE TREN ACCOUNT';
  String get cloudSyncCaps => _es ? 'SINCRONIZACIÓN TREN' : 'TREN CLOUD SYNC';
  String get cloudSyncSubtitle =>
      _es ? 'Copia y sincronización cifrada AES-256-GCM' : 'End-to-end AES-256-GCM encrypted backup & sync';
  String get cloudGuestBanner => _es
      ? 'Modo invitado local activo. La nube se conecta al definir SUPABASE_URL y SUPABASE_ANON_KEY.'
      : 'Local-First Guest Mode active. Cloud endpoints connect automatically once SUPABASE_URL and SUPABASE_ANON_KEY are supplied at build time.';
  String get cloudSignInTab => _es ? 'Iniciar sesión' : 'Sign In';
  String get cloudCreateAccountTab => _es ? 'Crear cuenta' : 'Create Account';
  String get cloudDisplayName => _es ? 'Nombre visible' : 'Display Name';
  String get cloudEmail => _es ? 'Correo electrónico' : 'Email';
  String get cloudPassword => _es ? 'Contraseña' : 'Password';
  String get cloudInvalidEmail => _es ? 'Introduce un correo válido.' : 'Enter a valid email address.';
  String get cloudShortPassword =>
      _es ? 'La contraseña debe tener al menos 6 caracteres.' : 'Password must be at least 6 characters.';
  String get cloudWorking => _es ? 'Procesando...' : 'Working...';
  String get cloudCreateAndVerify =>
      _es ? 'Crear cuenta y verificar correo' : 'Create Account & Verify Email';
  String get cloudResetPassword => _es ? 'Restablecer contraseña' : 'Reset password';
  String get cloudContinueGoogle => _es ? 'Continuar con Google' : 'Continue with Google';
  String get cloudContinueGuest =>
      _es ? 'Continuar en modo invitado (sin conexión)' : 'Continue in Guest Mode (Offline Only)';
  String get cloudGuestSubtitle => _es ? 'Modo invitado · Local primero' : 'Guest Mode · Local-First';
  String get cloudGuestCardTitle => _es ? 'Modo invitado (Local-First)' : 'Guest Mode (Offline-First)';
  String get cloudGuestZeroUpload =>
      _es ? 'Nada se sube hasta que inicies sesión' : 'Zero data uploaded until you sign in';
  String cloudProviderMeta(String provider, bool verified) => _es
      ? 'Proveedor: $provider · ${verified ? 'Verificado' : 'Pendiente de verificar'}'
      : 'Provider: $provider · ${verified ? 'Verified' : 'Pending Verification'}';
  String cloudProfileGuestMeta(int pending) => _es
      ? 'Modo invitado (Local-First) · $pending en cola'
      : 'Guest Mode (Local-First) · $pending queued';
  String cloudProfileSignedMeta(String who, int pending) =>
      _es ? '$who · $pending pendientes' : '$who · $pending pending';
  String get cloudConnectBtn =>
      _es ? 'Iniciar sesión / Conectar Supabase' : 'Sign In / Connect Supabase Account';
  String get cloudSyncNow => _es ? 'Sincronizar' : 'Sync Now';
  String get cloudSyncing => _es ? 'Sincronizando...' : 'Syncing...';
  String get cloudSignOut => _es ? 'Cerrar sesión' : 'Sign Out';
  String get cloudRecoverySection =>
      _es ? 'RECUPERACIÓN Y CLAVE (ARGON2ID)' : 'RECOVERY & KEY WRAP (ARGON2ID)';
  String get cloudRecoveryBlurb => _es
      ? 'Protege tu clave de cifrado local con una frase Argon2id y un código de recuperación sin conexión.'
      : 'Protect your client-side Data Encryption Key with an Argon2id passphrase and offline recovery code.';
  String get cloudPassphraseHint =>
      _es ? 'Frase de recuperación (mín. 8 caracteres)' : 'Recovery passphrase (min 8 chars)';
  String get cloudGenerateRecoveryBtn =>
      _es ? 'Generar clave de recuperación Argon2id' : 'Generate Argon2id Recovery Key';
  String get cloudRecoveryCodeTab => _es ? 'Código' : 'Recovery Code';
  String get cloudPassphraseTab => _es ? 'Frase' : 'Passphrase';
  String get cloudCodeHint => _es ? 'Introduce la frase' : 'Enter passphrase';
  String get cloudUnlockKeyBtn =>
      _es ? 'Desbloquear clave de recuperación' : 'Unlock Key from Recovery';
  String get cloudStorageSection =>
      _es ? 'COPIAS EN NUBE CIFRADAS' : 'ENCRYPTED STORAGE BACKUPS';
  String get cloudQueueSnapshotBtn =>
      _es ? 'Encolar instantánea cifrada local' : 'Queue Local Encrypted Snapshot';
  String get cloudUploadBackupBtn =>
      _es ? 'Subir .trenbak cifrado a la nube' : 'Upload Encrypted .trenbak to Cloud';
  String get cloudRestoreBackupBtn =>
      _es ? 'Restaurar última copia cifrada' : 'Restore Latest Encrypted Cloud Backup';
  String get cloudDeleteCloudBtn =>
      _es ? 'Eliminar cuenta y nube' : 'Delete Cloud Account & Storage';
  String get cloudDeleteAccountTitle => _es ? '¿Eliminar cuenta en la nube?' : 'Delete Cloud Account?';
  String get cloudDeleteAccountBody => _es
      ? 'Esto elimina permanentemente tu usuario, filas cifradas y fotos privadas en la nube. Los entrenos locales siguen en este teléfono.'
      : 'This permanently removes your cloud auth user, encrypted sync rows, and private storage photos. Local workouts stay on this phone unless wiped separately.';
  String get cloudDeleteAccountBtn => _es ? 'Eliminar cuenta' : 'Delete Account';
  String get cloudNeedPassphrase => _es
      ? 'Escribe una frase de recuperación de al menos 8 caracteres.'
      : 'Enter a recovery passphrase of at least 8 characters.';
  String get cloudRecoverySyncedMsg => _es
      ? 'Clave Argon2id envuelta y guardada en tu bóveda privada.'
      : 'Argon2id recovery key wrapped and synced to your private vault.';
  String get cloudRecoveryLocalMsg => _es
      ? 'Paquete de recuperación creado en local. Guarda tu código.'
      : 'Recovery bundle created locally. Save your code safely.';
  String get cloudEnterSecretMsg =>
      _es ? 'Introduce tu código o frase de recuperación.' : 'Enter your recovery code or passphrase first.';
  String get cloudNoBundleMsg =>
      _es ? 'No se encontró ningún paquete de recuperación.' : 'No recovery bundle found locally or on server.';
  String get cloudBadSecretMsg =>
      _es ? 'Frase o código de recuperación incorrecto.' : 'Incorrect passphrase or recovery code.';
  String get cloudSignInBackupMsg => _es
      ? 'Inicia sesión y desbloquea la clave para subir una copia cifrada.'
      : 'Sign in and unlock your key to upload an encrypted cloud backup.';
  String get cloudBackupUploadedMsg =>
      _es ? 'Archivo cifrado subido al almacenamiento privado.' : 'Uploaded encrypted archive to private Storage.';
  String get cloudBackupRestoredMsg =>
      _es ? 'Última copia cifrada restaurada.' : 'Restored latest encrypted backup.';
  String get cloudNoBackupMsg =>
      _es ? 'No hay copia cifrada o la clave no coincide.' : 'No encrypted backup found or key mismatch.';
  String get cloudDeletedMsg => _es
      ? 'Cuenta en la nube eliminada. Tus entrenos locales están a salvo.'
      : 'Cloud account deleted. Local offline workouts kept safe.';
  String get cloudDeleteFailedMsg => _es ? 'Error al eliminar la cuenta.' : 'Account deletion failed.';
  String get cloudCopiedMsg =>
      _es ? 'Código de recuperación copiado.' : 'Recovery code copied to clipboard.';
  String cloudQueuedCountMsg(int n) =>
      _es ? '$n entidades cifradas en cola local.' : 'Queued $n encrypted entities in offline store.';
}

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
