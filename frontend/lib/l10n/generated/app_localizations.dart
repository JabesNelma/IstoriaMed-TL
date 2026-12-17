import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_id.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_tet.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('id'),
    Locale('pt'),
    Locale('tet'),
  ];

  /// No description provided for @tabHome.
  ///
  /// In tet, this message translates to:
  /// **'Uma'**
  String get tabHome;

  /// No description provided for @tabIstoria.
  ///
  /// In tet, this message translates to:
  /// **'Istória'**
  String get tabIstoria;

  /// No description provided for @tabNotifications.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun'**
  String get tabNotifications;

  /// No description provided for @tabProfile.
  ///
  /// In tet, this message translates to:
  /// **'Perfil'**
  String get tabProfile;

  /// No description provided for @loadingData.
  ///
  /// In tet, this message translates to:
  /// **'Karega dadus'**
  String get loadingData;

  /// No description provided for @errorTitle.
  ///
  /// In tet, this message translates to:
  /// **'Mosu sala ida'**
  String get errorTitle;

  /// No description provided for @retry.
  ///
  /// In tet, this message translates to:
  /// **'Koko fali'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In tet, this message translates to:
  /// **'Kansela'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In tet, this message translates to:
  /// **'Taka'**
  String get close;

  /// No description provided for @save.
  ///
  /// In tet, this message translates to:
  /// **'Rai'**
  String get save;

  /// No description provided for @saving.
  ///
  /// In tet, this message translates to:
  /// **'Rai hela...'**
  String get saving;

  /// No description provided for @finish.
  ///
  /// In tet, this message translates to:
  /// **'Hotu'**
  String get finish;

  /// No description provided for @notRecorded.
  ///
  /// In tet, this message translates to:
  /// **'La rejista'**
  String get notRecorded;

  /// No description provided for @notFilled.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk hatama'**
  String get notFilled;

  /// No description provided for @unknown.
  ///
  /// In tet, this message translates to:
  /// **'La hatene'**
  String get unknown;

  /// No description provided for @accessDeniedTitle.
  ///
  /// In tet, this message translates to:
  /// **'Asesu nense'**
  String get accessDeniedTitle;

  /// No description provided for @demoIndicatorSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Indikador modu demo'**
  String get demoIndicatorSemantics;

  /// No description provided for @languageTitle.
  ///
  /// In tet, this message translates to:
  /// **'Lian'**
  String get languageTitle;

  /// No description provided for @languageTet.
  ///
  /// In tet, this message translates to:
  /// **'Tetum'**
  String get languageTet;

  /// No description provided for @languagePt.
  ///
  /// In tet, this message translates to:
  /// **'Português'**
  String get languagePt;

  /// No description provided for @languageId.
  ///
  /// In tet, this message translates to:
  /// **'Bahasa Indonesia'**
  String get languageId;

  /// No description provided for @rolePatient.
  ///
  /// In tet, this message translates to:
  /// **'Paziente'**
  String get rolePatient;

  /// No description provided for @roleDoctor.
  ///
  /// In tet, this message translates to:
  /// **'Doutór'**
  String get roleDoctor;

  /// No description provided for @roleNurse.
  ///
  /// In tet, this message translates to:
  /// **'Enfermeiru'**
  String get roleNurse;

  /// No description provided for @roleMidwife.
  ///
  /// In tet, this message translates to:
  /// **'Parteira'**
  String get roleMidwife;

  /// No description provided for @genderMale.
  ///
  /// In tet, this message translates to:
  /// **'Mane'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In tet, this message translates to:
  /// **'Feto'**
  String get genderFemale;

  /// No description provided for @genderOther.
  ///
  /// In tet, this message translates to:
  /// **'Seluk'**
  String get genderOther;

  /// No description provided for @genderUnknown.
  ///
  /// In tet, this message translates to:
  /// **'La hatene'**
  String get genderUnknown;

  /// No description provided for @shellPlaceholderMessage.
  ///
  /// In tet, this message translates to:
  /// **'Fundasaun aplikasaun rejistu médiku lokál offline-first.'**
  String get shellPlaceholderMessage;

  /// No description provided for @loadingActiveAccount.
  ///
  /// In tet, this message translates to:
  /// **'Karega konta ativa...'**
  String get loadingActiveAccount;

  /// No description provided for @activeAccountLoadError.
  ///
  /// In tet, this message translates to:
  /// **'Konta ativa fui karega husi database lokál.'**
  String get activeAccountLoadError;

  /// No description provided for @noActiveAccount.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha konta ativa atu hatudu.'**
  String get noActiveAccount;

  /// No description provided for @homeSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Pájina Uma'**
  String get homeSemantics;

  /// No description provided for @homeTitle.
  ///
  /// In tet, this message translates to:
  /// **'Uma'**
  String get homeTitle;

  /// No description provided for @homeNotLoadedMessage.
  ///
  /// In tet, this message translates to:
  /// **'Konta ativa seidauk karega. Halao aplikasaun husi main atu hatudu sumáriu Uma paziente.'**
  String get homeNotLoadedMessage;

  /// No description provided for @homeLoadingSummary.
  ///
  /// In tet, this message translates to:
  /// **'Karega sumáriu Uma...'**
  String get homeLoadingSummary;

  /// No description provided for @homeSummaryError.
  ///
  /// In tet, this message translates to:
  /// **'Sumáriu Uma fui karega husi database lokál.'**
  String get homeSummaryError;

  /// No description provided for @emergencyCardTitle.
  ///
  /// In tet, this message translates to:
  /// **'Karta Identidade Emerjénsia'**
  String get emergencyCardTitle;

  /// No description provided for @bloodTypeLabel.
  ///
  /// In tet, this message translates to:
  /// **'Grupu Sangue'**
  String get bloodTypeLabel;

  /// No description provided for @allergyLabel.
  ///
  /// In tet, this message translates to:
  /// **'Alérjia'**
  String get allergyLabel;

  /// No description provided for @allergyWarningTitle.
  ///
  /// In tet, this message translates to:
  /// **'Alerta Alérjia'**
  String get allergyWarningTitle;

  /// No description provided for @allergyUnknownCaption.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha rejistu alérjia ba konta ida ne\'e.'**
  String get allergyUnknownCaption;

  /// No description provided for @allergyNoneCaption.
  ///
  /// In tet, this message translates to:
  /// **'Laiha alérjia ne\'ebé rejista.'**
  String get allergyNoneCaption;

  /// No description provided for @allergyRecordedCaption.
  ///
  /// In tet, this message translates to:
  /// **'Verifika alérjia antes fó ai-moruk.'**
  String get allergyRecordedCaption;

  /// No description provided for @allergyPanelSemantics.
  ///
  /// In tet, this message translates to:
  /// **'{heading}: {value}. {caption}'**
  String allergyPanelSemantics(String heading, String value, String caption);

  /// No description provided for @medScheduleTitle.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu Ai-moruk Ohin'**
  String get medScheduleTitle;

  /// No description provided for @medScheduleAllDone.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun ai-moruk ohin hotu ona.'**
  String get medScheduleAllDone;

  /// No description provided for @medScheduleEmpty.
  ///
  /// In tet, this message translates to:
  /// **'Laiha oráriu ai-moruk ohin.'**
  String get medScheduleEmpty;

  /// No description provided for @nextCheckupTitle.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu Konsulta Tuir'**
  String get nextCheckupTitle;

  /// No description provided for @nextCheckupEmpty.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha oráriu konsulta tuir.'**
  String get nextCheckupEmpty;

  /// No description provided for @istoriaSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Pájina Istória'**
  String get istoriaSemantics;

  /// No description provided for @istoriaTitle.
  ///
  /// In tet, this message translates to:
  /// **'Istória'**
  String get istoriaTitle;

  /// No description provided for @istoriaNotLoadedMessage.
  ///
  /// In tet, this message translates to:
  /// **'Konta ativa seidauk karega. Halao aplikasaun husi main atu hatudu riwayat pemeriksaan pesoál.'**
  String get istoriaNotLoadedMessage;

  /// No description provided for @istoriaLoading.
  ///
  /// In tet, this message translates to:
  /// **'Karega riwayat pemeriksaan...'**
  String get istoriaLoading;

  /// No description provided for @istoriaError.
  ///
  /// In tet, this message translates to:
  /// **'Riwayat pemeriksaan fui karega husi database lokál.'**
  String get istoriaError;

  /// No description provided for @istoriaEmptyTitle.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha riwayat pemeriksaan'**
  String get istoriaEmptyTitle;

  /// No description provided for @istoriaEmptyMessage.
  ///
  /// In tet, this message translates to:
  /// **'Pemeriksaan ne\'ebé rejista ba konta ida ne\'e sei mosu iha ne\'e husi foun liu to\'o tuan liu.'**
  String get istoriaEmptyMessage;

  /// No description provided for @istoriaSelfTitle.
  ///
  /// In tet, this message translates to:
  /// **'Istória Pesoál'**
  String get istoriaSelfTitle;

  /// No description provided for @istoriaCount.
  ///
  /// In tet, this message translates to:
  /// **'{count} pemeriksaan • foun liu to\'o tuan liu'**
  String istoriaCount(int count);

  /// No description provided for @istoriaActiveOnly.
  ///
  /// In tet, this message translates to:
  /// **'Só pemeriksaan husi konta ativa mak hatudu.'**
  String get istoriaActiveOnly;

  /// No description provided for @istoriaDetailTitle.
  ///
  /// In tet, this message translates to:
  /// **'Detalle Pemeriksaan'**
  String get istoriaDetailTitle;

  /// No description provided for @istoriaRecordCardTitle.
  ///
  /// In tet, this message translates to:
  /// **'Rejistu Pemeriksaan'**
  String get istoriaRecordCardTitle;

  /// No description provided for @istoriaRecordDemoNote.
  ///
  /// In tet, this message translates to:
  /// **'Dadus simulasaun (DEMO) — lee de\'it.'**
  String get istoriaRecordDemoNote;

  /// No description provided for @fieldDate.
  ///
  /// In tet, this message translates to:
  /// **'Data'**
  String get fieldDate;

  /// No description provided for @fieldFacility.
  ///
  /// In tet, this message translates to:
  /// **'Fasilidade'**
  String get fieldFacility;

  /// No description provided for @fieldExaminer.
  ///
  /// In tet, this message translates to:
  /// **'Eksaminadór'**
  String get fieldExaminer;

  /// No description provided for @fieldChiefComplaint.
  ///
  /// In tet, this message translates to:
  /// **'Keluhan Utama'**
  String get fieldChiefComplaint;

  /// No description provided for @fieldSystolic.
  ///
  /// In tet, this message translates to:
  /// **'Presão Sangue Sistólika'**
  String get fieldSystolic;

  /// No description provided for @fieldDiastolic.
  ///
  /// In tet, this message translates to:
  /// **'Presão Sangue Diastólika'**
  String get fieldDiastolic;

  /// No description provided for @fieldTemperature.
  ///
  /// In tet, this message translates to:
  /// **'Temperatura Isin'**
  String get fieldTemperature;

  /// No description provided for @fieldWeight.
  ///
  /// In tet, this message translates to:
  /// **'Pezu Isin'**
  String get fieldWeight;

  /// No description provided for @fieldPulse.
  ///
  /// In tet, this message translates to:
  /// **'Batida Fuan'**
  String get fieldPulse;

  /// No description provided for @fieldDiagnosis.
  ///
  /// In tet, this message translates to:
  /// **'Diagnóstiku'**
  String get fieldDiagnosis;

  /// No description provided for @fieldTreatmentPlan.
  ///
  /// In tet, this message translates to:
  /// **'Planu Tratamentu'**
  String get fieldTreatmentPlan;

  /// No description provided for @fieldNextCheckup.
  ///
  /// In tet, this message translates to:
  /// **'Konsulta Tuir'**
  String get fieldNextCheckup;

  /// No description provided for @medicationsTitle.
  ///
  /// In tet, this message translates to:
  /// **'Ai-moruk / Reseita'**
  String get medicationsTitle;

  /// No description provided for @istoriaReadOnlyNote.
  ///
  /// In tet, this message translates to:
  /// **'Rejistu pemeriksaan lee de\'it. Metadadu eksaminadór no konteúdu SOAP la bele troka ka hamoos husi ekrãn ida ne\'e.'**
  String get istoriaReadOnlyNote;

  /// No description provided for @prescriptionDosage.
  ///
  /// In tet, this message translates to:
  /// **'Dose/regra uza: {dosage}'**
  String prescriptionDosage(String dosage);

  /// No description provided for @prescriptionFrequency.
  ///
  /// In tet, this message translates to:
  /// **'Frequénsia: {frequency}'**
  String prescriptionFrequency(String frequency);

  /// No description provided for @prescriptionDuration.
  ///
  /// In tet, this message translates to:
  /// **'Durasaun: {duration}'**
  String prescriptionDuration(String duration);

  /// No description provided for @prescriptionReminderTimes.
  ///
  /// In tet, this message translates to:
  /// **'Oras notifikasaun: {times}'**
  String prescriptionReminderTimes(String times);

  /// No description provided for @frequencyPerDay.
  ///
  /// In tet, this message translates to:
  /// **'{count} dala iha loron ida'**
  String frequencyPerDay(int count);

  /// No description provided for @durationDays.
  ///
  /// In tet, this message translates to:
  /// **'{count} loron'**
  String durationDays(int count);

  /// No description provided for @istoriaDiagnosisLine.
  ///
  /// In tet, this message translates to:
  /// **'Diagnóstiku: {diagnosis}'**
  String istoriaDiagnosisLine(String diagnosis);

  /// No description provided for @istoriaMedicationLine.
  ///
  /// In tet, this message translates to:
  /// **'Ai-moruk: {medications}'**
  String istoriaMedicationLine(String medications);

  /// No description provided for @istoriaExaminerLine.
  ///
  /// In tet, this message translates to:
  /// **'Eksaminadór: {name} ({role})'**
  String istoriaExaminerLine(String name, String role);

  /// No description provided for @openExamDetailSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Loke detalle pemeriksaan'**
  String get openExamDetailSemantics;

  /// No description provided for @notificationsSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Pájina Notifikasaun'**
  String get notificationsSemantics;

  /// No description provided for @notificationsHeaderTitle.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun & Lembretes'**
  String get notificationsHeaderTitle;

  /// No description provided for @notificationsNotLoadedMessage.
  ///
  /// In tet, this message translates to:
  /// **'Konta ativa seidauk karega. Halao aplikasaun husi main atu hatudu notifikasaun iha aplikasaun.'**
  String get notificationsNotLoadedMessage;

  /// No description provided for @notificationsLoading.
  ///
  /// In tet, this message translates to:
  /// **'Karega notifikasaun...'**
  String get notificationsLoading;

  /// No description provided for @notificationsError.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun fui karega husi database lokál.'**
  String get notificationsError;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha notifikasaun'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyMessage.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun iha aplikasaun (la\'ós push notification) ba ai-moruk no oráriu konsulta sei mosu iha ne\'e hafoin reseita ka oráriu konsulta rejista.'**
  String get notificationsEmptyMessage;

  /// No description provided for @notificationsSummary.
  ///
  /// In tet, this message translates to:
  /// **'{pending} seidauk hotu • {completed} hotu'**
  String notificationsSummary(int pending, int completed);

  /// No description provided for @notificationsInAppNotice.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun iha aplikasaun, la\'ós push notification. Notifikasaun ne\'ebé liu ona la marka hotu automatikamente.'**
  String get notificationsInAppNotice;

  /// No description provided for @notificationTypeMedication.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun Ai-moruk'**
  String get notificationTypeMedication;

  /// No description provided for @notificationTypeCheckup.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun Konsulta'**
  String get notificationTypeCheckup;

  /// No description provided for @notificationStatusCompleted.
  ///
  /// In tet, this message translates to:
  /// **'Hotu'**
  String get notificationStatusCompleted;

  /// No description provided for @notificationStatusPending.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk hotu'**
  String get notificationStatusPending;

  /// No description provided for @notificationCompletedAt.
  ///
  /// In tet, this message translates to:
  /// **'Hotu iha {value}'**
  String notificationCompletedAt(String value);

  /// No description provided for @markTaken.
  ///
  /// In tet, this message translates to:
  /// **'Uza ona'**
  String get markTaken;

  /// No description provided for @markTakenSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Notifikasaun ai-moruk marka ona uza.'**
  String get markTakenSuccess;

  /// No description provided for @markTakenError.
  ///
  /// In tet, this message translates to:
  /// **'Fui atu atualiza status notifikasaun. Koko fali.'**
  String get markTakenError;

  /// No description provided for @profileTitle.
  ///
  /// In tet, this message translates to:
  /// **'Perfil'**
  String get profileTitle;

  /// No description provided for @profileNotLoadedMessage.
  ///
  /// In tet, this message translates to:
  /// **'Konta ativa seidauk karega. Halao aplikasaun husi main atu hatudu perfil demo.'**
  String get profileNotLoadedMessage;

  /// No description provided for @profileQrButton.
  ///
  /// In tet, this message translates to:
  /// **'QR Code'**
  String get profileQrButton;

  /// No description provided for @profileFingerprintButton.
  ///
  /// In tet, this message translates to:
  /// **'Impressaun Fuan'**
  String get profileFingerprintButton;

  /// No description provided for @profileRoleSummaryPatient.
  ///
  /// In tet, this message translates to:
  /// **'Fitur paziente: perfil, istória pesoál, no notifikasaun.'**
  String get profileRoleSummaryPatient;

  /// No description provided for @profileRoleSummaryDoctor.
  ///
  /// In tet, this message translates to:
  /// **'Profesionál saúde: fitur paziente + pemeriksaan, SOAP, no reseita.'**
  String get profileRoleSummaryDoctor;

  /// No description provided for @profileRoleSummaryNurse.
  ///
  /// In tet, this message translates to:
  /// **'Profesionál saúde: fitur paziente + pemeriksaan ho S/O.'**
  String get profileRoleSummaryNurse;

  /// No description provided for @profileRoleSummaryMidwife.
  ///
  /// In tet, this message translates to:
  /// **'Profesionál saúde: fitur paziente + pemeriksaan ho S/O.'**
  String get profileRoleSummaryMidwife;

  /// No description provided for @profileRoleSwitcherTitle.
  ///
  /// In tet, this message translates to:
  /// **'Troka Role (SIMULASAUN)'**
  String get profileRoleSwitcherTitle;

  /// No description provided for @profileRoleSwitcherNotice.
  ///
  /// In tet, this message translates to:
  /// **'Só iha build debug/demo. Role ativa agora: {role}.'**
  String profileRoleSwitcherNotice(String role);

  /// No description provided for @profileRoleSwitcherButton.
  ///
  /// In tet, this message translates to:
  /// **'Troka Konta Demo'**
  String get profileRoleSwitcherButton;

  /// No description provided for @roleSwitchSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Konta demo ativa: {role}'**
  String roleSwitchSuccess(String role);

  /// No description provided for @roleSwitchError.
  ///
  /// In tet, this message translates to:
  /// **'Fui troka konta demo. Koko fali.'**
  String get roleSwitchError;

  /// No description provided for @profileDemoResetTitle.
  ///
  /// In tet, this message translates to:
  /// **'Reset Dadus Demo (SIMULASAUN)'**
  String get profileDemoResetTitle;

  /// No description provided for @profileDemoResetNotice.
  ///
  /// In tet, this message translates to:
  /// **'Só iha build debug/demo. Dadus lokál hotu sei troka ho dadus seed fiktu.'**
  String get profileDemoResetNotice;

  /// No description provided for @profileDemoResetButton.
  ///
  /// In tet, this message translates to:
  /// **'Reset Dadus Demo'**
  String get profileDemoResetButton;

  /// No description provided for @demoResetConfirmTitle.
  ///
  /// In tet, this message translates to:
  /// **'Reset dadus demo?'**
  String get demoResetConfirmTitle;

  /// No description provided for @demoResetConfirmMessage.
  ///
  /// In tet, this message translates to:
  /// **'Dadus pasíente, pemeriksaan, reseita, notifikasaun, no preferénsia lokál sei apaga no troka ho seed demo fiktu. Aksaun ida ne\'e la bele undo.'**
  String get demoResetConfirmMessage;

  /// No description provided for @demoResetConfirmAction.
  ///
  /// In tet, this message translates to:
  /// **'Reset'**
  String get demoResetConfirmAction;

  /// No description provided for @demoResetSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Dadus demo reset ona ba seed fiktu.'**
  String get demoResetSuccess;

  /// No description provided for @demoResetError.
  ///
  /// In tet, this message translates to:
  /// **'Falha reset dadus demo. Koko fali.'**
  String get demoResetError;

  /// No description provided for @demoResetInProgress.
  ///
  /// In tet, this message translates to:
  /// **'Reset dadus demo...'**
  String get demoResetInProgress;

  /// No description provided for @profileHistoryTitle.
  ///
  /// In tet, this message translates to:
  /// **'Sumáriu Riwayat Médiku'**
  String get profileHistoryTitle;

  /// No description provided for @profileHistoryLoading.
  ///
  /// In tet, this message translates to:
  /// **'Karega sumáriu riwayat...'**
  String get profileHistoryLoading;

  /// No description provided for @profileHistoryError.
  ///
  /// In tet, this message translates to:
  /// **'Sumáriu riwayat fui karega.'**
  String get profileHistoryError;

  /// No description provided for @profileHistoryEmpty.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha riwayat pemeriksaan ba konta ida ne\'e.'**
  String get profileHistoryEmpty;

  /// No description provided for @profileHistoryCount.
  ///
  /// In tet, this message translates to:
  /// **'{count} pemeriksaan rejistu'**
  String profileHistoryCount(int count);

  /// No description provided for @profileHistoryLast.
  ///
  /// In tet, this message translates to:
  /// **'Ikliu: {dateTime}'**
  String profileHistoryLast(String dateTime);

  /// No description provided for @profileViewIstoria.
  ///
  /// In tet, this message translates to:
  /// **'Haree Istória'**
  String get profileViewIstoria;

  /// No description provided for @profileCoverSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Imajen kapa perfil placeholder lokál'**
  String get profileCoverSemantics;

  /// No description provided for @profileAvatarSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Foto perfil placeholder lokál'**
  String get profileAvatarSemantics;

  /// No description provided for @roleBadgeSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Badge role {role}'**
  String roleBadgeSemantics(String role);

  /// No description provided for @qrDialogTitle.
  ///
  /// In tet, this message translates to:
  /// **'QR Identidade'**
  String get qrDialogTitle;

  /// No description provided for @qrDialogNote.
  ///
  /// In tet, this message translates to:
  /// **'Só iha identifier demo random la-sensítivu. La\'ós inklui naran, data moris, alérjia, diagnóstiku, ka dadus saúde seluk.'**
  String get qrDialogNote;

  /// No description provided for @qrSemantics.
  ///
  /// In tet, this message translates to:
  /// **'QR identifier demo la-sensítivu'**
  String get qrSemantics;

  /// No description provided for @fingerprintDialogTitle.
  ///
  /// In tet, this message translates to:
  /// **'Verifikasaun Impressaun Fuan'**
  String get fingerprintDialogTitle;

  /// No description provided for @fingerprintSimulationNote.
  ///
  /// In tet, this message translates to:
  /// **'Uza sensor impressaun fuan aparelhu. Imajen/template biometriku la rai; só token dummy ne\'ebé mapa ba paziente demo. Fallback simulasaun disponível ho label SIMULASAUN.'**
  String get fingerprintSimulationNote;

  /// No description provided for @runningSimulation.
  ///
  /// In tet, this message translates to:
  /// **'Halao simulasaun...'**
  String get runningSimulation;

  /// No description provided for @runSimulation.
  ///
  /// In tet, this message translates to:
  /// **'Halao Simulasaun'**
  String get runSimulation;

  /// No description provided for @simulationFailed.
  ///
  /// In tet, this message translates to:
  /// **'Simulasaun fui halao. Koko fali.'**
  String get simulationFailed;

  /// No description provided for @repeatSimulation.
  ///
  /// In tet, this message translates to:
  /// **'Repete Simulasaun'**
  String get repeatSimulation;

  /// No description provided for @noDemoPatientMatch.
  ///
  /// In tet, this message translates to:
  /// **'Laiha paziente demo ne\'ebé koresponde ho simulasaun ida ne\'e.'**
  String get noDemoPatientMatch;

  /// No description provided for @matchedDemoPatient.
  ///
  /// In tet, this message translates to:
  /// **'Koresponde ho paziente demo:'**
  String get matchedDemoPatient;

  /// No description provided for @simulationStatusDummy.
  ///
  /// In tet, this message translates to:
  /// **'Status: SIMULASAUN (dummy, la\'ós identidade ofisiál)'**
  String get simulationStatusDummy;

  /// No description provided for @roleSwitcherDialogTitle.
  ///
  /// In tet, this message translates to:
  /// **'Troka Role'**
  String get roleSwitcherDialogTitle;

  /// No description provided for @roleSwitcherDialogNote.
  ///
  /// In tet, this message translates to:
  /// **'SIMULASAUN — hili role sei troka konta ativa ba konta dummy role ne\'e. Role konta la troka.'**
  String get roleSwitcherDialogNote;

  /// No description provided for @roleSelectionTitle.
  ///
  /// In tet, this message translates to:
  /// **'Hili Role Demo'**
  String get roleSelectionTitle;

  /// No description provided for @roleSelectionSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Halao aplikasaun ho konta dummy ba role ne\'ebé hili.'**
  String get roleSelectionSubtitle;

  /// No description provided for @roleSelectionDemoLabel.
  ///
  /// In tet, this message translates to:
  /// **'DEMO / SIMULASAUN'**
  String get roleSelectionDemoLabel;

  /// No description provided for @roleSelectionDemoNote.
  ///
  /// In tet, this message translates to:
  /// **'SIMULASAUN — Dadus no konta hotu fiktu. Hili role sei troka konta ativa ba akun dummy role ne\'e; role konta la troka.'**
  String get roleSelectionDemoNote;

  /// No description provided for @roleSelectionContinue.
  ///
  /// In tet, this message translates to:
  /// **'Kontinua'**
  String get roleSelectionContinue;

  /// No description provided for @roleSelectionContinuing.
  ///
  /// In tet, this message translates to:
  /// **'Halo konta ativa...'**
  String get roleSelectionContinuing;

  /// No description provided for @roleSelectionError.
  ///
  /// In tet, this message translates to:
  /// **'Fui troka konta demo. Koko fali.'**
  String get roleSelectionError;

  /// No description provided for @roleSelectionOptionSemantics.
  ///
  /// In tet, this message translates to:
  /// **'{role}: {summary}'**
  String roleSelectionOptionSemantics(String role, String summary);

  /// No description provided for @roleSelectionSelectedSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Role {role} hili'**
  String roleSelectionSelectedSemantics(String role);

  /// No description provided for @biodataTitle.
  ///
  /// In tet, this message translates to:
  /// **'Biodata'**
  String get biodataTitle;

  /// No description provided for @biodataFullName.
  ///
  /// In tet, this message translates to:
  /// **'Naran kompletu'**
  String get biodataFullName;

  /// No description provided for @biodataBirthDate.
  ///
  /// In tet, this message translates to:
  /// **'Data moris'**
  String get biodataBirthDate;

  /// No description provided for @biodataGender.
  ///
  /// In tet, this message translates to:
  /// **'Jéneru'**
  String get biodataGender;

  /// No description provided for @biodataMunicipality.
  ///
  /// In tet, this message translates to:
  /// **'Município'**
  String get biodataMunicipality;

  /// No description provided for @biodataPostu.
  ///
  /// In tet, this message translates to:
  /// **'Postu'**
  String get biodataPostu;

  /// No description provided for @biodataSuco.
  ///
  /// In tet, this message translates to:
  /// **'Suco'**
  String get biodataSuco;

  /// No description provided for @biodataAldeia.
  ///
  /// In tet, this message translates to:
  /// **'Aldeia'**
  String get biodataAldeia;

  /// No description provided for @biodataPhone.
  ///
  /// In tet, this message translates to:
  /// **'Númeru telefone'**
  String get biodataPhone;

  /// No description provided for @patientSearchTitle.
  ///
  /// In tet, this message translates to:
  /// **'Pemeriksaan Paziente'**
  String get patientSearchTitle;

  /// No description provided for @examinationTitle.
  ///
  /// In tet, this message translates to:
  /// **'Pemeriksaan Paziente'**
  String get examinationTitle;

  /// No description provided for @examinationDeniedMessage.
  ///
  /// In tet, this message translates to:
  /// **'Pemeriksaan paziente só disponível ba doutór, enfermeiru, no parteira.'**
  String get examinationDeniedMessage;

  /// No description provided for @patientSearchDeniedMessage.
  ///
  /// In tet, this message translates to:
  /// **'Flow pemeriksaan paziente só disponível ba doutór, enfermeiru, no parteira.'**
  String get patientSearchDeniedMessage;

  /// No description provided for @simulatedBiometricTitle.
  ///
  /// In tet, this message translates to:
  /// **'Identifikasaun Impressaun Fuan'**
  String get simulatedBiometricTitle;

  /// No description provided for @simulatedBiometricNote.
  ///
  /// In tet, this message translates to:
  /// **'Uza sensor impressaun fuan aparelhu. Se la disponível, fallback SIMULASAUN sei hili paziente demo ne\'ebé mapa. Imajen/template biometriku la rai.'**
  String get simulatedBiometricNote;

  /// No description provided for @biometricDialogTitle.
  ///
  /// In tet, this message translates to:
  /// **'Verifikasaun Impressaun Fuan'**
  String get biometricDialogTitle;

  /// No description provided for @biometricRunButton.
  ///
  /// In tet, this message translates to:
  /// **'Halao Simulasaun (SIMULASAUN)'**
  String get biometricRunButton;

  /// No description provided for @biometricSelectedTitle.
  ///
  /// In tet, this message translates to:
  /// **'Paziente demo hili:'**
  String get biometricSelectedTitle;

  /// No description provided for @biometricNoMapped.
  ///
  /// In tet, this message translates to:
  /// **'La iha paziente demo ne\'ebé mapa ba token ne\'e.'**
  String get biometricNoMapped;

  /// No description provided for @openExamination.
  ///
  /// In tet, this message translates to:
  /// **'Loke Pemeriksaan'**
  String get openExamination;

  /// No description provided for @patientSearchIntro.
  ///
  /// In tet, this message translates to:
  /// **'Buka paziente bazeia ba parte naran, tinan moris, ka data moris. Dadus só husi database lokál aparelhu.'**
  String get patientSearchIntro;

  /// No description provided for @patientSearchNameLabel.
  ///
  /// In tet, this message translates to:
  /// **'Naran paziente'**
  String get patientSearchNameLabel;

  /// No description provided for @patientSearchNameHint.
  ///
  /// In tet, this message translates to:
  /// **'Taka parte naran'**
  String get patientSearchNameHint;

  /// No description provided for @patientSearchBirthYearLabel.
  ///
  /// In tet, this message translates to:
  /// **'Tinan moris'**
  String get patientSearchBirthYearLabel;

  /// No description provided for @patientSearchBirthYearHint.
  ///
  /// In tet, this message translates to:
  /// **'ez: 1998'**
  String get patientSearchBirthYearHint;

  /// No description provided for @patientSearchBirthDateLabel.
  ///
  /// In tet, this message translates to:
  /// **'Data moris'**
  String get patientSearchBirthDateLabel;

  /// No description provided for @pickBirthDate.
  ///
  /// In tet, this message translates to:
  /// **'Hili data moris'**
  String get pickBirthDate;

  /// No description provided for @patientSearchSubmit.
  ///
  /// In tet, this message translates to:
  /// **'Buka Paziente'**
  String get patientSearchSubmit;

  /// No description provided for @patientSearchReset.
  ///
  /// In tet, this message translates to:
  /// **'Reset'**
  String get patientSearchReset;

  /// No description provided for @patientSearchRegister.
  ///
  /// In tet, this message translates to:
  /// **'Rejista Paziente Foun'**
  String get patientSearchRegister;

  /// No description provided for @patientSearchError.
  ///
  /// In tet, this message translates to:
  /// **'Buka paziente fui hetan husi database lokál.'**
  String get patientSearchError;

  /// No description provided for @patientSearchEmpty.
  ///
  /// In tet, this message translates to:
  /// **'Laiha paziente ne\'ebé koresponde ho buka ka filtrus.'**
  String get patientSearchEmpty;

  /// No description provided for @patientSearchCount.
  ///
  /// In tet, this message translates to:
  /// **'{count} paziente hetan'**
  String patientSearchCount(int count);

  /// No description provided for @patientSearchAmbiguous.
  ///
  /// In tet, this message translates to:
  /// **'Paziente barak koresponde. Hili rezultadu ida eksplisitamente atu paziente ne\'ebé examina la ambígu.'**
  String get patientSearchAmbiguous;

  /// No description provided for @patientResultBirth.
  ///
  /// In tet, this message translates to:
  /// **'Moris: {date}'**
  String patientResultBirth(String date);

  /// No description provided for @patientResultGender.
  ///
  /// In tet, this message translates to:
  /// **'Jéneru: {gender}'**
  String patientResultGender(String gender);

  /// No description provided for @patientResultId.
  ///
  /// In tet, this message translates to:
  /// **'ID: {id}'**
  String patientResultId(String id);

  /// No description provided for @newPatientRegistered.
  ///
  /// In tet, this message translates to:
  /// **'Paziente foun rejista ho susesu: {name}'**
  String newPatientRegistered(String name);

  /// No description provided for @registrationTitle.
  ///
  /// In tet, this message translates to:
  /// **'Rejista Paziente Foun'**
  String get registrationTitle;

  /// No description provided for @registrationDeniedMessage.
  ///
  /// In tet, this message translates to:
  /// **'Rejistu paziente foun só disponível ba doutór, enfermeiru, no parteira.'**
  String get registrationDeniedMessage;

  /// No description provided for @registrationIntro.
  ///
  /// In tet, this message translates to:
  /// **'Rejista paziente foun. Naran kompletu no data moris obrigatóriu. Númeru telefone opsionál atu paziente laiha telefone bele rejista.'**
  String get registrationIntro;

  /// No description provided for @registrationNameLabel.
  ///
  /// In tet, this message translates to:
  /// **'Naran kompletu *'**
  String get registrationNameLabel;

  /// No description provided for @registrationNameHint.
  ///
  /// In tet, this message translates to:
  /// **'Naran paziente'**
  String get registrationNameHint;

  /// No description provided for @registrationGenderLabel.
  ///
  /// In tet, this message translates to:
  /// **'Jéneru (opsionál)'**
  String get registrationGenderLabel;

  /// No description provided for @registrationBloodTypeLabel.
  ///
  /// In tet, this message translates to:
  /// **'Grupu sangue (opsionál)'**
  String get registrationBloodTypeLabel;

  /// No description provided for @registrationPhoneLabel.
  ///
  /// In tet, this message translates to:
  /// **'Númeru telefone (opsionál)'**
  String get registrationPhoneLabel;

  /// No description provided for @registrationPhoneHint.
  ///
  /// In tet, this message translates to:
  /// **'Bele husik mamuk'**
  String get registrationPhoneHint;

  /// No description provided for @registrationAllergiesLabel.
  ///
  /// In tet, this message translates to:
  /// **'Alérjia (opsionál)'**
  String get registrationAllergiesLabel;

  /// No description provided for @registrationMunicipalityLabel.
  ///
  /// In tet, this message translates to:
  /// **'Município (opsionál)'**
  String get registrationMunicipalityLabel;

  /// No description provided for @registrationPostuLabel.
  ///
  /// In tet, this message translates to:
  /// **'Postu (opsionál)'**
  String get registrationPostuLabel;

  /// No description provided for @registrationSucoLabel.
  ///
  /// In tet, this message translates to:
  /// **'Suco (opsionál)'**
  String get registrationSucoLabel;

  /// No description provided for @registrationAldeiaLabel.
  ///
  /// In tet, this message translates to:
  /// **'Aldeia (opsionál)'**
  String get registrationAldeiaLabel;

  /// No description provided for @registrationSave.
  ///
  /// In tet, this message translates to:
  /// **'Rai Paziente'**
  String get registrationSave;

  /// No description provided for @registrationSaving.
  ///
  /// In tet, this message translates to:
  /// **'Rai hela...'**
  String get registrationSaving;

  /// No description provided for @registrationSavedTitle.
  ///
  /// In tet, this message translates to:
  /// **'Paziente rejista ho susesu'**
  String get registrationSavedTitle;

  /// No description provided for @registrationDuplicateTitle.
  ///
  /// In tet, this message translates to:
  /// **'Posibilidade duplikasaun paziente'**
  String get registrationDuplicateTitle;

  /// No description provided for @registrationDuplicateMessage.
  ///
  /// In tet, this message translates to:
  /// **'Paziente ho naran no data moris hanesan rejista ona. Verifika fali atu evita duplikasaun. Dadus la junta automatikamente.'**
  String get registrationDuplicateMessage;

  /// No description provided for @registrationDuplicateContinue.
  ///
  /// In tet, this message translates to:
  /// **'Rai Nafatin'**
  String get registrationDuplicateContinue;

  /// No description provided for @registrationDone.
  ///
  /// In tet, this message translates to:
  /// **'Hotu'**
  String get registrationDone;

  /// No description provided for @registrationSubmitError.
  ///
  /// In tet, this message translates to:
  /// **'Paziente fui rai ba database lokál. Verifika dadus no koko fali.'**
  String get registrationSubmitError;

  /// No description provided for @registrationRoleLine.
  ///
  /// In tet, this message translates to:
  /// **'Role: {role}'**
  String registrationRoleLine(String role);

  /// No description provided for @registrationPhoneLine.
  ///
  /// In tet, this message translates to:
  /// **'Telefone: {phone}'**
  String registrationPhoneLine(String phone);

  /// No description provided for @registrationSavedLocal.
  ///
  /// In tet, this message translates to:
  /// **'Dadus rai iha database lokál aparelhu.'**
  String get registrationSavedLocal;

  /// No description provided for @examinationPatientCardTitle.
  ///
  /// In tet, this message translates to:
  /// **'Paziente ne\'ebé examina'**
  String get examinationPatientCardTitle;

  /// No description provided for @examinationSessionTitle.
  ///
  /// In tet, this message translates to:
  /// **'Sesaun pemeriksaan'**
  String get examinationSessionTitle;

  /// No description provided for @examinationActiveAccount.
  ///
  /// In tet, this message translates to:
  /// **'Konta ativa: {name} ({id})'**
  String examinationActiveAccount(String name, String id);

  /// No description provided for @examinationSessionNote.
  ///
  /// In tet, this message translates to:
  /// **'Paziente ne\'ebé examina hili ketak no la troka konta ativa. Tab pesoál sei hatudu dadus konta ativa nafatin.'**
  String get examinationSessionNote;

  /// No description provided for @preExamSectionTitle.
  ///
  /// In tet, this message translates to:
  /// **'Sumáriu antes pemeriksaan'**
  String get preExamSectionTitle;

  /// No description provided for @preExamAllergyWarningTitle.
  ///
  /// In tet, this message translates to:
  /// **'Alerta alérjia'**
  String get preExamAllergyWarningTitle;

  /// No description provided for @preExamAllergyUnknownTitle.
  ///
  /// In tet, this message translates to:
  /// **'Alérjia seidauk hatene'**
  String get preExamAllergyUnknownTitle;

  /// No description provided for @preExamAllergyUnknownMessage.
  ///
  /// In tet, this message translates to:
  /// **'Dadus alérjia paziente seidauk hatama. Status ida ne\'e la hanesan ho \'laiha alérjia\'.'**
  String get preExamAllergyUnknownMessage;

  /// No description provided for @preExamAllergyNoneTitle.
  ///
  /// In tet, this message translates to:
  /// **'Laiha alérjia ne\'ebé hatene'**
  String get preExamAllergyNoneTitle;

  /// No description provided for @preExamPriorExaminersTitle.
  ///
  /// In tet, this message translates to:
  /// **'Eksaminadór anterior'**
  String get preExamPriorExaminersTitle;

  /// No description provided for @preExamPriorExaminersEmpty.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha eksaminadór anterior ba paziente ida ne\'e.'**
  String get preExamPriorExaminersEmpty;

  /// No description provided for @preExamHistoryTitle.
  ///
  /// In tet, this message translates to:
  /// **'Riwayat pemeriksaan anterior'**
  String get preExamHistoryTitle;

  /// No description provided for @preExamHistoryEmpty.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha riwayat pemeriksaan anterior ba paziente ida ne\'e.'**
  String get preExamHistoryEmpty;

  /// No description provided for @preExamSummaryLoadError.
  ///
  /// In tet, this message translates to:
  /// **'Sumáriu riwayat fui karega husi database lokál.'**
  String get preExamSummaryLoadError;

  /// No description provided for @preExamLastExaminer.
  ///
  /// In tet, this message translates to:
  /// **'Ikliu: {date}'**
  String preExamLastExaminer(String date);

  /// No description provided for @preExamHistoryComplaint.
  ///
  /// In tet, this message translates to:
  /// **'Keluhan: {value}'**
  String preExamHistoryComplaint(String value);

  /// No description provided for @preExamHistoryExaminer.
  ///
  /// In tet, this message translates to:
  /// **'Eksaminadór: {name} ({role})'**
  String preExamHistoryExaminer(String name, String role);

  /// No description provided for @preExamAllergySemantics.
  ///
  /// In tet, this message translates to:
  /// **'Alerta alérjia: {text}'**
  String preExamAllergySemantics(String text);

  /// No description provided for @soapSectionTitle.
  ///
  /// In tet, this message translates to:
  /// **'Formuláriu SOAP'**
  String get soapSectionTitle;

  /// No description provided for @soapStageTitle.
  ///
  /// In tet, this message translates to:
  /// **'Etapa 2: Subjective, Objective, Assessment & Plan'**
  String get soapStageTitle;

  /// No description provided for @soapStageNote.
  ///
  /// In tet, this message translates to:
  /// **'Hatama keluhan utama no sinais vitál. Diagnóstiku, reseita, no data konsulta só doutór mak bele hatama. Verifika fali antes rai pemeriksaan.'**
  String get soapStageNote;

  /// No description provided for @soapSectionSubjective.
  ///
  /// In tet, this message translates to:
  /// **'S — Subjective'**
  String get soapSectionSubjective;

  /// No description provided for @soapSectionObjective.
  ///
  /// In tet, this message translates to:
  /// **'O — Objective'**
  String get soapSectionObjective;

  /// No description provided for @soapSectionAssessment.
  ///
  /// In tet, this message translates to:
  /// **'A — Assessment'**
  String get soapSectionAssessment;

  /// No description provided for @soapSectionPlan.
  ///
  /// In tet, this message translates to:
  /// **'P — Plan'**
  String get soapSectionPlan;

  /// No description provided for @soapAssessmentQuickTitle.
  ///
  /// In tet, this message translates to:
  /// **'Diagnóstiku lalais'**
  String get soapAssessmentQuickTitle;

  /// No description provided for @soapAssessmentQuickHint.
  ///
  /// In tet, this message translates to:
  /// **'Hili ida se apropriadu (opsionál).'**
  String get soapAssessmentQuickHint;

  /// No description provided for @soapFreeDiagnosisLabel.
  ///
  /// In tet, this message translates to:
  /// **'Diagnóstiku livre (opsionál)'**
  String get soapFreeDiagnosisLabel;

  /// No description provided for @soapFreeDiagnosisHint.
  ///
  /// In tet, this message translates to:
  /// **'ez: Gastroenterite akuta'**
  String get soapFreeDiagnosisHint;

  /// No description provided for @soapPlanNoteLabel.
  ///
  /// In tet, this message translates to:
  /// **'Nota planu (opsionál)'**
  String get soapPlanNoteLabel;

  /// No description provided for @soapPlanNoteHint.
  ///
  /// In tet, this message translates to:
  /// **'ez: Deskansa, konsulta 3 loron'**
  String get soapPlanNoteHint;

  /// No description provided for @soapPrescriptionsTitle.
  ///
  /// In tet, this message translates to:
  /// **'Reseita'**
  String get soapPrescriptionsTitle;

  /// No description provided for @soapPrescriptionsEmptyNote.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha reseita. Hatama item reseita ida ka husik mamuk.'**
  String get soapPrescriptionsEmptyNote;

  /// No description provided for @soapPrescriptionItemTitle.
  ///
  /// In tet, this message translates to:
  /// **'Reseita'**
  String get soapPrescriptionItemTitle;

  /// No description provided for @soapMedicineNameLabel.
  ///
  /// In tet, this message translates to:
  /// **'Naran ai-moruk *'**
  String get soapMedicineNameLabel;

  /// No description provided for @soapDosageLabel.
  ///
  /// In tet, this message translates to:
  /// **'Dose/regra uza *'**
  String get soapDosageLabel;

  /// No description provided for @soapFrequencyLabel.
  ///
  /// In tet, this message translates to:
  /// **'Frequénsia ba loron *'**
  String get soapFrequencyLabel;

  /// No description provided for @soapDurationLabel.
  ///
  /// In tet, this message translates to:
  /// **'Durasaun (loron) *'**
  String get soapDurationLabel;

  /// No description provided for @soapReminderTimesLabel.
  ///
  /// In tet, this message translates to:
  /// **'Oras notifikasaun (HH:mm, separa ho vírgula, opsionál)'**
  String get soapReminderTimesLabel;

  /// No description provided for @soapReminderTimesHint.
  ///
  /// In tet, this message translates to:
  /// **'ez: 08:00, 20:00'**
  String get soapReminderTimesHint;

  /// No description provided for @soapAddPrescription.
  ///
  /// In tet, this message translates to:
  /// **'Hatama reseita'**
  String get soapAddPrescription;

  /// No description provided for @soapRemovePrescription.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos reseita'**
  String get soapRemovePrescription;

  /// No description provided for @soapNextCheckupLabel.
  ///
  /// In tet, this message translates to:
  /// **'Data konsulta (opsionál)'**
  String get soapNextCheckupLabel;

  /// No description provided for @soapNextCheckupHint.
  ///
  /// In tet, this message translates to:
  /// **'YYYY-MM-DD'**
  String get soapNextCheckupHint;

  /// No description provided for @soapPickNextCheckup.
  ///
  /// In tet, this message translates to:
  /// **'Hili data konsulta'**
  String get soapPickNextCheckup;

  /// No description provided for @soapAppointmentSection.
  ///
  /// In tet, this message translates to:
  /// **'Data konsulta'**
  String get soapAppointmentSection;

  /// No description provided for @soapRoleRestrictedTitle.
  ///
  /// In tet, this message translates to:
  /// **'Asesu A/P limitadu'**
  String get soapRoleRestrictedTitle;

  /// No description provided for @soapRoleRestrictedMessage.
  ///
  /// In tet, this message translates to:
  /// **'Parte Assessment (A), Plan (P), reseita, no data konsulta só doutór mak bele hatama. Enfermeiru no parteira hatama S/O de\'it.'**
  String get soapRoleRestrictedMessage;

  /// No description provided for @soapSummaryDiagnosis.
  ///
  /// In tet, this message translates to:
  /// **'Diagnóstiku'**
  String get soapSummaryDiagnosis;

  /// No description provided for @soapSummaryPlanNote.
  ///
  /// In tet, this message translates to:
  /// **'Nota planu'**
  String get soapSummaryPlanNote;

  /// No description provided for @soapSummaryPrescriptions.
  ///
  /// In tet, this message translates to:
  /// **'Reseita'**
  String get soapSummaryPrescriptions;

  /// No description provided for @soapSummaryPrescriptionEmpty.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk hatama'**
  String get soapSummaryPrescriptionEmpty;

  /// No description provided for @soapSummaryNextCheckup.
  ///
  /// In tet, this message translates to:
  /// **'Data konsulta'**
  String get soapSummaryNextCheckup;

  /// No description provided for @soapComplaintLabel.
  ///
  /// In tet, this message translates to:
  /// **'Keluhan utama *'**
  String get soapComplaintLabel;

  /// No description provided for @soapComplaintHint.
  ///
  /// In tet, this message translates to:
  /// **'ez: Keluhan utama paziente'**
  String get soapComplaintHint;

  /// No description provided for @soapComplaintDetailLabel.
  ///
  /// In tet, this message translates to:
  /// **'Deskrisaun adisionál (opsionál)'**
  String get soapComplaintDetailLabel;

  /// No description provided for @soapSystolicLabel.
  ///
  /// In tet, this message translates to:
  /// **'Presão sangue sistólika (mmHg)'**
  String get soapSystolicLabel;

  /// No description provided for @soapDiastolicLabel.
  ///
  /// In tet, this message translates to:
  /// **'Presão sangue diastólika (mmHg)'**
  String get soapDiastolicLabel;

  /// No description provided for @soapTemperatureLabel.
  ///
  /// In tet, this message translates to:
  /// **'Temperatura isin (°C)'**
  String get soapTemperatureLabel;

  /// No description provided for @soapWeightLabel.
  ///
  /// In tet, this message translates to:
  /// **'Pezu isin (kg)'**
  String get soapWeightLabel;

  /// No description provided for @soapPulseLabel.
  ///
  /// In tet, this message translates to:
  /// **'Batida fuan (bpm)'**
  String get soapPulseLabel;

  /// No description provided for @soapOptionalHint.
  ///
  /// In tet, this message translates to:
  /// **'Opsionál — bele husik mamuk'**
  String get soapOptionalHint;

  /// No description provided for @soapVitalsNote.
  ///
  /// In tet, this message translates to:
  /// **'Sinais vitál hotu opsionál. Hatama de\'it ne\'ebé sukat.'**
  String get soapVitalsNote;

  /// No description provided for @soapSubmitButton.
  ///
  /// In tet, this message translates to:
  /// **'Valida Formuláriu SOAP'**
  String get soapSubmitButton;

  /// No description provided for @soapValidatedTitle.
  ///
  /// In tet, this message translates to:
  /// **'Input SOAP valida'**
  String get soapValidatedTitle;

  /// No description provided for @soapValidatedStageNote.
  ///
  /// In tet, this message translates to:
  /// **'Valor valida ona no prontu atu rai ba rejistu médiku.'**
  String get soapValidatedStageNote;

  /// No description provided for @soapSaveButton.
  ///
  /// In tet, this message translates to:
  /// **'Rai Pemeriksaan'**
  String get soapSaveButton;

  /// No description provided for @soapSavingButton.
  ///
  /// In tet, this message translates to:
  /// **'Rai hela...'**
  String get soapSavingButton;

  /// No description provided for @soapSaveSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Pemeriksaan rai ho susesu ba rejistu médiku.'**
  String get soapSaveSuccess;

  /// No description provided for @soapSaveImmutableNote.
  ///
  /// In tet, this message translates to:
  /// **'Rejistu pemeriksaan no metadadu eksaminadór la bele edita ka hamoos.'**
  String get soapSaveImmutableNote;

  /// No description provided for @soapSaveError.
  ///
  /// In tet, this message translates to:
  /// **'Pemeriksaan fui rai. Laiha dadus rai; koko fali.'**
  String get soapSaveError;

  /// No description provided for @soapExtremeDialogTitle.
  ///
  /// In tet, this message translates to:
  /// **'Konfirmasaun valor ekstremu'**
  String get soapExtremeDialogTitle;

  /// No description provided for @soapExtremeDialogMessage.
  ///
  /// In tet, this message translates to:
  /// **'Valor balun iha liur intervalu input ne\'ebé razoável. Verifika fali antes kontinua. Valor la koregi automatikamente.'**
  String get soapExtremeDialogMessage;

  /// No description provided for @soapExtremeCancel.
  ///
  /// In tet, this message translates to:
  /// **'Verifika Fali'**
  String get soapExtremeCancel;

  /// No description provided for @soapExtremeConfirm.
  ///
  /// In tet, this message translates to:
  /// **'Kontinua Nafatin'**
  String get soapExtremeConfirm;

  /// No description provided for @soapFieldSystolic.
  ///
  /// In tet, this message translates to:
  /// **'Presão sangue sistólika'**
  String get soapFieldSystolic;

  /// No description provided for @soapFieldDiastolic.
  ///
  /// In tet, this message translates to:
  /// **'Presão sangue diastólika'**
  String get soapFieldDiastolic;

  /// No description provided for @soapFieldTemperature.
  ///
  /// In tet, this message translates to:
  /// **'Temperatura isin'**
  String get soapFieldTemperature;

  /// No description provided for @soapFieldWeight.
  ///
  /// In tet, this message translates to:
  /// **'Pezu isin'**
  String get soapFieldWeight;

  /// No description provided for @soapFieldPulse.
  ///
  /// In tet, this message translates to:
  /// **'Batida fuan'**
  String get soapFieldPulse;

  /// No description provided for @soapExtremeWarning.
  ///
  /// In tet, this message translates to:
  /// **'{field} ({value} {unit}) iha liur intervalu razoável {min}–{max} {unit}.'**
  String soapExtremeWarning(
    String field,
    String value,
    String unit,
    String min,
    String max,
  );

  /// No description provided for @soapSummaryComplaint.
  ///
  /// In tet, this message translates to:
  /// **'Keluhan utama'**
  String get soapSummaryComplaint;

  /// No description provided for @soapSummaryDetail.
  ///
  /// In tet, this message translates to:
  /// **'Deskrisaun adisionál'**
  String get soapSummaryDetail;

  /// No description provided for @soapSummaryBloodPressure.
  ///
  /// In tet, this message translates to:
  /// **'Presão sangue'**
  String get soapSummaryBloodPressure;

  /// No description provided for @soapSummaryTemperature.
  ///
  /// In tet, this message translates to:
  /// **'Temperatura isin'**
  String get soapSummaryTemperature;

  /// No description provided for @soapSummaryWeight.
  ///
  /// In tet, this message translates to:
  /// **'Pezu isin'**
  String get soapSummaryWeight;

  /// No description provided for @soapSummaryPulse.
  ///
  /// In tet, this message translates to:
  /// **'Batida fuan'**
  String get soapSummaryPulse;

  /// No description provided for @soapPrescriptionSummary.
  ///
  /// In tet, this message translates to:
  /// **'{medicine} ({dosage}, {frequency}x/loron, {duration} loron)'**
  String soapPrescriptionSummary(
    String medicine,
    String dosage,
    int frequency,
    int duration,
  );

  /// No description provided for @validationNameRequired.
  ///
  /// In tet, this message translates to:
  /// **'Naran kompletu obrigatóriu'**
  String get validationNameRequired;

  /// No description provided for @validationBirthGroup.
  ///
  /// In tet, this message translates to:
  /// **'Data moris obrigatóriu'**
  String get validationBirthGroup;

  /// No description provided for @validationBirthInvalid.
  ///
  /// In tet, this message translates to:
  /// **'Data moris la valida'**
  String get validationBirthInvalid;

  /// No description provided for @validationBirthFuture.
  ///
  /// In tet, this message translates to:
  /// **'Data moris la bele iha futuru'**
  String get validationBirthFuture;

  /// No description provided for @validationDateFormat.
  ///
  /// In tet, this message translates to:
  /// **'Formatu data tenke YYYY-MM-DD'**
  String get validationDateFormat;

  /// No description provided for @validationYearFormat.
  ///
  /// In tet, this message translates to:
  /// **'Tinan moris tenke 4 dígitu (1900–2200)'**
  String get validationYearFormat;

  /// No description provided for @validationYearRange.
  ///
  /// In tet, this message translates to:
  /// **'Tinan moris tenke iha 1900 no 2200'**
  String get validationYearRange;

  /// No description provided for @validationDateControlInvalid.
  ///
  /// In tet, this message translates to:
  /// **'Data konsulta la valida'**
  String get validationDateControlInvalid;

  /// No description provided for @validationDateControlPast.
  ///
  /// In tet, this message translates to:
  /// **'Data konsulta la bele antes data pemeriksaan'**
  String get validationDateControlPast;

  /// No description provided for @validationDateFormatCheckup.
  ///
  /// In tet, this message translates to:
  /// **'Formatu data tenke YYYY-MM-DD (ez: 2026-12-31)'**
  String get validationDateFormatCheckup;

  /// No description provided for @validationQuickDiagnosisUnknown.
  ///
  /// In tet, this message translates to:
  /// **'Eskolla diagnóstiku lalais la rekese'**
  String get validationQuickDiagnosisUnknown;

  /// No description provided for @validationMedicineRequired.
  ///
  /// In tet, this message translates to:
  /// **'Naran ai-moruk obrigatóriu'**
  String get validationMedicineRequired;

  /// No description provided for @validationDosageRequired.
  ///
  /// In tet, this message translates to:
  /// **'Dose/regra uza obrigatóriu'**
  String get validationDosageRequired;

  /// No description provided for @validationFrequencyRequired.
  ///
  /// In tet, this message translates to:
  /// **'Frequénsia ba loron obrigatória'**
  String get validationFrequencyRequired;

  /// No description provided for @validationDurationRequired.
  ///
  /// In tet, this message translates to:
  /// **'Durasaun loron obrigatória'**
  String get validationDurationRequired;

  /// No description provided for @validationReminderFormat.
  ///
  /// In tet, this message translates to:
  /// **'Oras notifikasaun tenke formatu HH:mm (ez: 08:00, 20:00)'**
  String get validationReminderFormat;

  /// No description provided for @validationNumberInvalid.
  ///
  /// In tet, this message translates to:
  /// **'Hatama númeru ne\'ebé valida'**
  String get validationNumberInvalid;

  /// No description provided for @validationNumberNegative.
  ///
  /// In tet, this message translates to:
  /// **'Valor la bele negativu'**
  String get validationNumberNegative;

  /// No description provided for @validationNumberPositive.
  ///
  /// In tet, this message translates to:
  /// **'Valor tenke liu 0'**
  String get validationNumberPositive;

  /// No description provided for @validationNumberWhole.
  ///
  /// In tet, this message translates to:
  /// **'Tenke númeru inteiru'**
  String get validationNumberWhole;

  /// No description provided for @validationComplaintRequired.
  ///
  /// In tet, this message translates to:
  /// **'Keluhan utama obrigatóriu'**
  String get validationComplaintRequired;

  /// No description provided for @unitBloodPressure.
  ///
  /// In tet, this message translates to:
  /// **'mmHg'**
  String get unitBloodPressure;

  /// No description provided for @unitTemperature.
  ///
  /// In tet, this message translates to:
  /// **'°C'**
  String get unitTemperature;

  /// No description provided for @unitWeight.
  ///
  /// In tet, this message translates to:
  /// **'kg'**
  String get unitWeight;

  /// No description provided for @unitPulse.
  ///
  /// In tet, this message translates to:
  /// **'bpm'**
  String get unitPulse;

  /// No description provided for @unsavedChangesTitle.
  ///
  /// In tet, this message translates to:
  /// **'Mudansa seidauk rai'**
  String get unsavedChangesTitle;

  /// No description provided for @unsavedChangesMessage.
  ///
  /// In tet, this message translates to:
  /// **'Iha mudansa ne\'ebé seidauk rai. Diferente sai la rai?'**
  String get unsavedChangesMessage;

  /// No description provided for @unsavedChangesStay.
  ///
  /// In tet, this message translates to:
  /// **'Nafatin iha ne\'e'**
  String get unsavedChangesStay;

  /// No description provided for @unsavedChangesDiscard.
  ///
  /// In tet, this message translates to:
  /// **'Sai la rai'**
  String get unsavedChangesDiscard;

  /// No description provided for @patientResultOpenSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Loke pemeriksaan ba {name}'**
  String patientResultOpenSemantics(String name);

  /// No description provided for @notificationCompleteSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Marka {title} ona uza'**
  String notificationCompleteSemantics(String title);

  /// No description provided for @loadingPatientSearch.
  ///
  /// In tet, this message translates to:
  /// **'Buka paziente...'**
  String get loadingPatientSearch;

  /// No description provided for @loadingPreExamSummary.
  ///
  /// In tet, this message translates to:
  /// **'Karega sumáriu antes pemeriksaan...'**
  String get loadingPreExamSummary;

  /// No description provided for @settingsTitle.
  ///
  /// In tet, this message translates to:
  /// **'Konfigurasaun'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Atur preferénsia aplikasaun lokál. Mudansa lian aplika kedas.'**
  String get settingsSubtitle;

  /// No description provided for @biometricPromptReason.
  ///
  /// In tet, this message translates to:
  /// **'Autentika atu identifika pasiente demo'**
  String get biometricPromptReason;

  /// No description provided for @biometricRealNote.
  ///
  /// In tet, this message translates to:
  /// **'Uza sensor impressaun fuan aparelhu. Imajen/template biometriku la rai; só token dummy ne\'ebé mapa ba paziente demo. Fallback simulasaun disponível ho label SIMULASAUN.'**
  String get biometricRealNote;

  /// No description provided for @biometricVerifyButton.
  ///
  /// In tet, this message translates to:
  /// **'Verifika Impressaun Fuan'**
  String get biometricVerifyButton;

  /// No description provided for @biometricVerifying.
  ///
  /// In tet, this message translates to:
  /// **'Verifika impressaun fuan...'**
  String get biometricVerifying;

  /// No description provided for @biometricAuthFailed.
  ///
  /// In tet, this message translates to:
  /// **'Verifikasaun impressaun fuan falla. Koko fali ka uza simulasaun.'**
  String get biometricAuthFailed;

  /// No description provided for @biometricAuthCancelled.
  ///
  /// In tet, this message translates to:
  /// **'Verifikasaun impressaun fuan kancela.'**
  String get biometricAuthCancelled;

  /// No description provided for @biometricAuthUnavailable.
  ///
  /// In tet, this message translates to:
  /// **'Aparelhu ne\'e la suporta biometriku ka plugin la disponível.'**
  String get biometricAuthUnavailable;

  /// No description provided for @biometricAuthNotEnrolled.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha impressaun fuan rejistadu iha aparelhu.'**
  String get biometricAuthNotEnrolled;

  /// No description provided for @biometricAuthLockedOut.
  ///
  /// In tet, this message translates to:
  /// **'Biometriku tama tempu naruk tanba tentativa barak. Koko fali depois.'**
  String get biometricAuthLockedOut;

  /// No description provided for @biometricAuthError.
  ///
  /// In tet, this message translates to:
  /// **'Erru iha verifikasaun biometriku. Koko fali ka uza simulasaun.'**
  String get biometricAuthError;

  /// No description provided for @biometricFallbackHint.
  ///
  /// In tet, this message translates to:
  /// **'Se aparelhu/emulator la suporta impressaun fuan, uza simulasaun ho label SIMULASAUN.'**
  String get biometricFallbackHint;

  /// No description provided for @roleAdmin.
  ///
  /// In tet, this message translates to:
  /// **'Administrador Ospitál'**
  String get roleAdmin;

  /// No description provided for @profileRoleSummaryAdmin.
  ///
  /// In tet, this message translates to:
  /// **'Operasaun ospitál: rejista paziente, estoke ai-moruk, oráriu doutór, no konsulta ohin.'**
  String get profileRoleSummaryAdmin;

  /// No description provided for @roleSelectionNoAccount.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha konta ba role ida ne\'e. Rejista paziente liu husi role Administrador.'**
  String get roleSelectionNoAccount;

  /// No description provided for @adminTabOverview.
  ///
  /// In tet, this message translates to:
  /// **'Operasaun'**
  String get adminTabOverview;

  /// No description provided for @adminTabConsultations.
  ///
  /// In tet, this message translates to:
  /// **'Konsulta Ohin'**
  String get adminTabConsultations;

  /// No description provided for @adminTabStock.
  ///
  /// In tet, this message translates to:
  /// **'Estoke Ai-moruk'**
  String get adminTabStock;

  /// No description provided for @adminTabSchedules.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu Doutór'**
  String get adminTabSchedules;

  /// No description provided for @adminOverviewTitle.
  ///
  /// In tet, this message translates to:
  /// **'Operasaun Admin'**
  String get adminOverviewTitle;

  /// No description provided for @adminOverviewSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Jere rejistu paziente no operasaun ospitál. Admin la hakerek rekam médiku ka SOAP.'**
  String get adminOverviewSubtitle;

  /// No description provided for @adminOverviewRegisterTitle.
  ///
  /// In tet, this message translates to:
  /// **'Rejista Paziente Foun'**
  String get adminOverviewRegisterTitle;

  /// No description provided for @adminOverviewRegisterDescription.
  ///
  /// In tet, this message translates to:
  /// **'Hatama paziente foun ba database lokál, inklui paziente la iha telefone.'**
  String get adminOverviewRegisterDescription;

  /// No description provided for @adminOverviewRegisterButton.
  ///
  /// In tet, this message translates to:
  /// **'Rejista Paziente'**
  String get adminOverviewRegisterButton;

  /// No description provided for @adminOverviewPatientsNote.
  ///
  /// In tet, this message translates to:
  /// **'Iha instalasaun foun, dadus paziente hahu mamuk. Rejista paziente liu husi butaun leten.'**
  String get adminOverviewPatientsNote;

  /// No description provided for @adminOverviewConsultationsNote.
  ///
  /// In tet, this message translates to:
  /// **'Konsulta ohin: hare de\'it rekam médiku ne\'ebé kria ohin.'**
  String get adminOverviewConsultationsNote;

  /// No description provided for @adminOverviewStockNote.
  ///
  /// In tet, this message translates to:
  /// **'Estoke ai-moruk: aumenta, edita, ka hamenus estoke no haree indikador stok menipis.'**
  String get adminOverviewStockNote;

  /// No description provided for @adminOverviewSchedulesNote.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu doutór: hatama oráriu no marka hadir ka la hadir.'**
  String get adminOverviewSchedulesNote;

  /// No description provided for @adminConsultationsTitle.
  ///
  /// In tet, this message translates to:
  /// **'Konsulta Ohin'**
  String get adminConsultationsTitle;

  /// No description provided for @adminConsultationsSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Lista konsulta ne\'ebé rejista ohin (data lokál). Hare de\'it — admin la bele muda ka hamoos rekam médiku.'**
  String get adminConsultationsSubtitle;

  /// No description provided for @adminConsultationsLoading.
  ///
  /// In tet, this message translates to:
  /// **'Karega konsulta ohin...'**
  String get adminConsultationsLoading;

  /// No description provided for @adminConsultationsError.
  ///
  /// In tet, this message translates to:
  /// **'Konsulta ohin fui karega husi database lokál.'**
  String get adminConsultationsError;

  /// No description provided for @adminConsultationsEmptyTitle.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha konsulta ohin'**
  String get adminConsultationsEmptyTitle;

  /// No description provided for @adminConsultationsEmptyMessage.
  ///
  /// In tet, this message translates to:
  /// **'Rekam médiku ne\'ebé kria ohin sei mosu iha ne\'e.'**
  String get adminConsultationsEmptyMessage;

  /// No description provided for @adminConsultationsCount.
  ///
  /// In tet, this message translates to:
  /// **'{count} konsulta ohin'**
  String adminConsultationsCount(int count);

  /// No description provided for @adminConsultationPatientLabel.
  ///
  /// In tet, this message translates to:
  /// **'Paziente'**
  String get adminConsultationPatientLabel;

  /// No description provided for @adminConsultationExaminerLabel.
  ///
  /// In tet, this message translates to:
  /// **'Doutór/Pemeriksa'**
  String get adminConsultationExaminerLabel;

  /// No description provided for @adminConsultationTimeLabel.
  ///
  /// In tet, this message translates to:
  /// **'Oras'**
  String get adminConsultationTimeLabel;

  /// No description provided for @adminConsultationComplaintLabel.
  ///
  /// In tet, this message translates to:
  /// **'Keluhan'**
  String get adminConsultationComplaintLabel;

  /// No description provided for @adminConsultationDiagnosisLabel.
  ///
  /// In tet, this message translates to:
  /// **'Diagnóstiku'**
  String get adminConsultationDiagnosisLabel;

  /// No description provided for @adminConsultationFacilityLabel.
  ///
  /// In tet, this message translates to:
  /// **'Fasilidade'**
  String get adminConsultationFacilityLabel;

  /// No description provided for @adminConsultationsDateLabel.
  ///
  /// In tet, this message translates to:
  /// **'Data ohin: {date}'**
  String adminConsultationsDateLabel(String date);

  /// No description provided for @adminStockTitle.
  ///
  /// In tet, this message translates to:
  /// **'Estoke Ai-moruk'**
  String get adminStockTitle;

  /// No description provided for @adminStockSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Jere estoke ai-moruk ospitál no haree indikador stok menipis.'**
  String get adminStockSubtitle;

  /// No description provided for @adminStockLoading.
  ///
  /// In tet, this message translates to:
  /// **'Karega estoke ai-moruk...'**
  String get adminStockLoading;

  /// No description provided for @adminStockError.
  ///
  /// In tet, this message translates to:
  /// **'Estoke ai-moruk fui karega husi database lokál.'**
  String get adminStockError;

  /// No description provided for @adminStockEmptyTitle.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha estoke ai-moruk'**
  String get adminStockEmptyTitle;

  /// No description provided for @adminStockEmptyMessage.
  ///
  /// In tet, this message translates to:
  /// **'Hatama ai-moruk foun atu hahu jere estoke.'**
  String get adminStockEmptyMessage;

  /// No description provided for @adminStockAddButton.
  ///
  /// In tet, this message translates to:
  /// **'Aumenta Ai-moruk'**
  String get adminStockAddButton;

  /// No description provided for @adminStockAddSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Aumenta ai-moruk foun'**
  String get adminStockAddSemantics;

  /// No description provided for @adminStockDialogAddTitle.
  ///
  /// In tet, this message translates to:
  /// **'Aumenta Ai-moruk'**
  String get adminStockDialogAddTitle;

  /// No description provided for @adminStockDialogEditTitle.
  ///
  /// In tet, this message translates to:
  /// **'Edita Ai-moruk'**
  String get adminStockDialogEditTitle;

  /// No description provided for @adminStockNameLabel.
  ///
  /// In tet, this message translates to:
  /// **'Naran ai-moruk *'**
  String get adminStockNameLabel;

  /// No description provided for @adminStockNameHint.
  ///
  /// In tet, this message translates to:
  /// **'Ez: Paracetamol'**
  String get adminStockNameHint;

  /// No description provided for @adminStockQuantityLabel.
  ///
  /// In tet, this message translates to:
  /// **'Kuantidade stok *'**
  String get adminStockQuantityLabel;

  /// No description provided for @adminStockUnitLabel.
  ///
  /// In tet, this message translates to:
  /// **'Unidade *'**
  String get adminStockUnitLabel;

  /// No description provided for @adminStockUnitHint.
  ///
  /// In tet, this message translates to:
  /// **'Ez: tablete, frasku'**
  String get adminStockUnitHint;

  /// No description provided for @adminStockMinimumLabel.
  ///
  /// In tet, this message translates to:
  /// **'Batas mínimu *'**
  String get adminStockMinimumLabel;

  /// No description provided for @adminStockSave.
  ///
  /// In tet, this message translates to:
  /// **'Rai'**
  String get adminStockSave;

  /// No description provided for @adminStockLowBadge.
  ///
  /// In tet, this message translates to:
  /// **'Stok menipis'**
  String get adminStockLowBadge;

  /// No description provided for @adminStockNormalBadge.
  ///
  /// In tet, this message translates to:
  /// **'Stok seguru'**
  String get adminStockNormalBadge;

  /// No description provided for @adminStockQuantityValue.
  ///
  /// In tet, this message translates to:
  /// **'{quantity} {unit}'**
  String adminStockQuantityValue(int quantity, String unit);

  /// No description provided for @adminStockMinimumValue.
  ///
  /// In tet, this message translates to:
  /// **'Mín. {minimum} {unit}'**
  String adminStockMinimumValue(int minimum, String unit);

  /// No description provided for @adminStockIncrease.
  ///
  /// In tet, this message translates to:
  /// **'Aumenta stok'**
  String get adminStockIncrease;

  /// No description provided for @adminStockDecrease.
  ///
  /// In tet, this message translates to:
  /// **'Hamenus stok'**
  String get adminStockDecrease;

  /// No description provided for @adminStockEdit.
  ///
  /// In tet, this message translates to:
  /// **'Edita ai-moruk'**
  String get adminStockEdit;

  /// No description provided for @adminStockDelete.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos ai-moruk'**
  String get adminStockDelete;

  /// No description provided for @adminStockIncreaseSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Aumenta stok {name}'**
  String adminStockIncreaseSemantics(String name);

  /// No description provided for @adminStockDecreaseSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Hamenus stok {name}'**
  String adminStockDecreaseSemantics(String name);

  /// No description provided for @adminStockEditSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Edita ai-moruk {name}'**
  String adminStockEditSemantics(String name);

  /// No description provided for @adminStockDeleteSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos ai-moruk {name}'**
  String adminStockDeleteSemantics(String name);

  /// No description provided for @adminStockDeleteTitle.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos ai-moruk?'**
  String get adminStockDeleteTitle;

  /// No description provided for @adminStockDeleteMessage.
  ///
  /// In tet, this message translates to:
  /// **'Ai-moruk {name} sei hamoos husi estoke. Asaun ida ne\'e la bele fila fali.'**
  String adminStockDeleteMessage(String name);

  /// No description provided for @adminStockDeleteConfirm.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos'**
  String get adminStockDeleteConfirm;

  /// No description provided for @adminStockValidationName.
  ///
  /// In tet, this message translates to:
  /// **'Naran ai-moruk obrigatóriu'**
  String get adminStockValidationName;

  /// No description provided for @adminStockValidationQuantity.
  ///
  /// In tet, this message translates to:
  /// **'Kuantidade tenke númeru inteiru 0 ka liu'**
  String get adminStockValidationQuantity;

  /// No description provided for @adminStockValidationUnit.
  ///
  /// In tet, this message translates to:
  /// **'Unidade obrigatória'**
  String get adminStockValidationUnit;

  /// No description provided for @adminStockValidationMinimum.
  ///
  /// In tet, this message translates to:
  /// **'Batas mínimu tenke númeru inteiru 0 ka liu'**
  String get adminStockValidationMinimum;

  /// No description provided for @adminStockSaveError.
  ///
  /// In tet, this message translates to:
  /// **'Estoke fui rai ba database lokál.'**
  String get adminStockSaveError;

  /// No description provided for @adminStockDeleteError.
  ///
  /// In tet, this message translates to:
  /// **'Estoke fui hamoos husi database lokál.'**
  String get adminStockDeleteError;

  /// No description provided for @adminStockAdjustError.
  ///
  /// In tet, this message translates to:
  /// **'Kuantidade estoke fui muda.'**
  String get adminStockAdjustError;

  /// No description provided for @adminStockCreatedSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Ai-moruk {name} rai ona.'**
  String adminStockCreatedSuccess(String name);

  /// No description provided for @adminStockUpdatedSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Ai-moruk {name} update ona.'**
  String adminStockUpdatedSuccess(String name);

  /// No description provided for @adminStockDeletedSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Ai-moruk {name} hamoos ona.'**
  String adminStockDeletedSuccess(String name);

  /// No description provided for @adminStockInsufficientMessage.
  ///
  /// In tet, this message translates to:
  /// **'Stok la naton atu hamenus.'**
  String get adminStockInsufficientMessage;

  /// No description provided for @adminSchedulesTitle.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu Doutór'**
  String get adminSchedulesTitle;

  /// No description provided for @adminSchedulesSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Jere oráriu no hadir doutór. Filtra data no oras atu haree doutór ne\'ebé serbisu ka la hadir.'**
  String get adminSchedulesSubtitle;

  /// No description provided for @adminSchedulesFilterTitle.
  ///
  /// In tet, this message translates to:
  /// **'Filtra data no oras'**
  String get adminSchedulesFilterTitle;

  /// No description provided for @adminSchedulesDateLabel.
  ///
  /// In tet, this message translates to:
  /// **'Data'**
  String get adminSchedulesDateLabel;

  /// No description provided for @adminSchedulesTimeLabel.
  ///
  /// In tet, this message translates to:
  /// **'Oras'**
  String get adminSchedulesTimeLabel;

  /// No description provided for @adminSchedulesPickDate.
  ///
  /// In tet, this message translates to:
  /// **'Hili data oráriu'**
  String get adminSchedulesPickDate;

  /// No description provided for @adminSchedulesPickTime.
  ///
  /// In tet, this message translates to:
  /// **'Hili oras filtru'**
  String get adminSchedulesPickTime;

  /// No description provided for @adminSchedulesLoading.
  ///
  /// In tet, this message translates to:
  /// **'Karega oráriu doutór...'**
  String get adminSchedulesLoading;

  /// No description provided for @adminSchedulesError.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu doutór fui karega husi database lokál.'**
  String get adminSchedulesError;

  /// No description provided for @adminSchedulesEmptyTitle.
  ///
  /// In tet, this message translates to:
  /// **'Laiha oráriu doutór'**
  String get adminSchedulesEmptyTitle;

  /// No description provided for @adminSchedulesEmptyMessage.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha oráriu doutór ba data no oras ne\'e.'**
  String get adminSchedulesEmptyMessage;

  /// No description provided for @adminSchedulesCount.
  ///
  /// In tet, this message translates to:
  /// **'{count} oráriu'**
  String adminSchedulesCount(int count);

  /// No description provided for @adminSchedulesListHeading.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu ativu {date} oras {time}'**
  String adminSchedulesListHeading(String date, String time);

  /// No description provided for @adminSchedulesAddButton.
  ///
  /// In tet, this message translates to:
  /// **'Aumenta Oráriu'**
  String get adminSchedulesAddButton;

  /// No description provided for @adminSchedulesDialogAddTitle.
  ///
  /// In tet, this message translates to:
  /// **'Aumenta Oráriu Doutór'**
  String get adminSchedulesDialogAddTitle;

  /// No description provided for @adminSchedulesDialogEditTitle.
  ///
  /// In tet, this message translates to:
  /// **'Edita Oráriu Doutór'**
  String get adminSchedulesDialogEditTitle;

  /// No description provided for @adminSchedulesDoctorLabel.
  ///
  /// In tet, this message translates to:
  /// **'Doutór *'**
  String get adminSchedulesDoctorLabel;

  /// No description provided for @adminSchedulesStartTimeLabel.
  ///
  /// In tet, this message translates to:
  /// **'Oras hahu (HH:mm) *'**
  String get adminSchedulesStartTimeLabel;

  /// No description provided for @adminSchedulesEndTimeLabel.
  ///
  /// In tet, this message translates to:
  /// **'Oras remata (HH:mm) *'**
  String get adminSchedulesEndTimeLabel;

  /// No description provided for @adminSchedulesPresentLabel.
  ///
  /// In tet, this message translates to:
  /// **'Hadir'**
  String get adminSchedulesPresentLabel;

  /// No description provided for @adminSchedulesPresentYes.
  ///
  /// In tet, this message translates to:
  /// **'Hadir'**
  String get adminSchedulesPresentYes;

  /// No description provided for @adminSchedulesPresentNo.
  ///
  /// In tet, this message translates to:
  /// **'La hadir'**
  String get adminSchedulesPresentNo;

  /// No description provided for @adminSchedulesSave.
  ///
  /// In tet, this message translates to:
  /// **'Rai'**
  String get adminSchedulesSave;

  /// No description provided for @adminSchedulesPresentBadge.
  ///
  /// In tet, this message translates to:
  /// **'Hadir'**
  String get adminSchedulesPresentBadge;

  /// No description provided for @adminSchedulesAbsentBadge.
  ///
  /// In tet, this message translates to:
  /// **'La hadir / absen'**
  String get adminSchedulesAbsentBadge;

  /// No description provided for @adminSchedulesShiftValue.
  ///
  /// In tet, this message translates to:
  /// **'{start}–{end}'**
  String adminSchedulesShiftValue(String start, String end);

  /// No description provided for @adminSchedulesDelete.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos oráriu'**
  String get adminSchedulesDelete;

  /// No description provided for @adminSchedulesDeleteTitle.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos oráriu?'**
  String get adminSchedulesDeleteTitle;

  /// No description provided for @adminSchedulesDeleteMessage.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu {name} sei hamoos. Asaun ida ne\'e la bele fila fali.'**
  String adminSchedulesDeleteMessage(String name);

  /// No description provided for @adminSchedulesDeleteConfirm.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos'**
  String get adminSchedulesDeleteConfirm;

  /// No description provided for @adminSchedulesMarkPresent.
  ///
  /// In tet, this message translates to:
  /// **'Marka hadir'**
  String get adminSchedulesMarkPresent;

  /// No description provided for @adminSchedulesMarkAbsent.
  ///
  /// In tet, this message translates to:
  /// **'Marka la hadir'**
  String get adminSchedulesMarkAbsent;

  /// No description provided for @adminSchedulesAttendanceSemantics.
  ///
  /// In tet, this message translates to:
  /// **'{name}: {status}'**
  String adminSchedulesAttendanceSemantics(String name, String status);

  /// No description provided for @adminSchedulesValidationDoctor.
  ///
  /// In tet, this message translates to:
  /// **'Doutór obrigatóriu'**
  String get adminSchedulesValidationDoctor;

  /// No description provided for @adminSchedulesValidationTime.
  ///
  /// In tet, this message translates to:
  /// **'Oras tenke formatu HH:mm'**
  String get adminSchedulesValidationTime;

  /// No description provided for @adminSchedulesValidationStartEnd.
  ///
  /// In tet, this message translates to:
  /// **'Oras hahu tenke antes oras remata'**
  String get adminSchedulesValidationStartEnd;

  /// No description provided for @adminSchedulesNoDoctors.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha akun doutór.'**
  String get adminSchedulesNoDoctors;

  /// No description provided for @adminSchedulesSaveError.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu fui rai ba database lokál.'**
  String get adminSchedulesSaveError;

  /// No description provided for @adminSchedulesDeleteError.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu fui hamoos husi database lokál.'**
  String get adminSchedulesDeleteError;

  /// No description provided for @adminSchedulesAttendanceError.
  ///
  /// In tet, this message translates to:
  /// **'Estadu hadir fui update.'**
  String get adminSchedulesAttendanceError;

  /// No description provided for @adminSchedulesSavedSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu {name} rai ona.'**
  String adminSchedulesSavedSuccess(String name);

  /// No description provided for @adminSchedulesDeletedSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Oráriu hamoos ona.'**
  String get adminSchedulesDeletedSuccess;

  /// No description provided for @adminSchedulesAttendanceUpdated.
  ///
  /// In tet, this message translates to:
  /// **'{name}: {status}'**
  String adminSchedulesAttendanceUpdated(String name, String status);

  /// No description provided for @adminSchedulesDeleteSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Hamoos oráriu {name}'**
  String adminSchedulesDeleteSemantics(String name);

  /// No description provided for @adminSchedulesEditSemantics.
  ///
  /// In tet, this message translates to:
  /// **'Edita oráriu {name}'**
  String adminSchedulesEditSemantics(String name);

  /// No description provided for @authWelcomeTitle.
  ///
  /// In tet, this message translates to:
  /// **'Bemvindu ba IstoriaMed-TL'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Tama ka rejista hanesan pasiente atu asesu rejistu mediku Ita-Boot nian.'**
  String get authWelcomeSubtitle;

  /// No description provided for @authLoginTitle.
  ///
  /// In tet, this message translates to:
  /// **'Tama'**
  String get authLoginTitle;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Uza email ka naran uza-na\'in no liafuan-passe.'**
  String get authLoginSubtitle;

  /// No description provided for @authIdentifierLabel.
  ///
  /// In tet, this message translates to:
  /// **'Email ka naran uza-na\'in'**
  String get authIdentifierLabel;

  /// No description provided for @authIdentifierHint.
  ///
  /// In tet, this message translates to:
  /// **'naran@email.com ka uza-na\'in'**
  String get authIdentifierHint;

  /// No description provided for @authPasswordLabel.
  ///
  /// In tet, this message translates to:
  /// **'Liafuan-passe'**
  String get authPasswordLabel;

  /// No description provided for @authPasswordHint.
  ///
  /// In tet, this message translates to:
  /// **'Mínimu 8 karakter'**
  String get authPasswordHint;

  /// No description provided for @authLoginButton.
  ///
  /// In tet, this message translates to:
  /// **'Tama'**
  String get authLoginButton;

  /// No description provided for @authLoginLoading.
  ///
  /// In tet, this message translates to:
  /// **'Hein tama...'**
  String get authLoginLoading;

  /// No description provided for @authNoAccountPrompt.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha konta?'**
  String get authNoAccountPrompt;

  /// No description provided for @authRegisterTitle.
  ///
  /// In tet, this message translates to:
  /// **'Rejistu Pasiente'**
  String get authRegisterTitle;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In tet, this message translates to:
  /// **'Rejistu públiku kria de\'it konta pasiente. Obreiru saúde no admin kria husi jestaun unidade.'**
  String get authRegisterSubtitle;

  /// No description provided for @authFullNameLabel.
  ///
  /// In tet, this message translates to:
  /// **'Naran kompletu *'**
  String get authFullNameLabel;

  /// No description provided for @authBirthDateLabel.
  ///
  /// In tet, this message translates to:
  /// **'Data moris'**
  String get authBirthDateLabel;

  /// No description provided for @authGenderLabel.
  ///
  /// In tet, this message translates to:
  /// **'Sexu'**
  String get authGenderLabel;

  /// No description provided for @authBloodTypeLabel.
  ///
  /// In tet, this message translates to:
  /// **'Grupu raan'**
  String get authBloodTypeLabel;

  /// No description provided for @authAllergiesLabel.
  ///
  /// In tet, this message translates to:
  /// **'Alergia'**
  String get authAllergiesLabel;

  /// No description provided for @authMunicipalityLabel.
  ///
  /// In tet, this message translates to:
  /// **'Munisípiu / enderesu'**
  String get authMunicipalityLabel;

  /// No description provided for @authPostuLabel.
  ///
  /// In tet, this message translates to:
  /// **'Postu'**
  String get authPostuLabel;

  /// No description provided for @authSucoLabel.
  ///
  /// In tet, this message translates to:
  /// **'Suku'**
  String get authSucoLabel;

  /// No description provided for @authAldeiaLabel.
  ///
  /// In tet, this message translates to:
  /// **'Aldeia'**
  String get authAldeiaLabel;

  /// No description provided for @authPhoneOptionalLabel.
  ///
  /// In tet, this message translates to:
  /// **'Telefone (opsional)'**
  String get authPhoneOptionalLabel;

  /// No description provided for @authEmailLabel.
  ///
  /// In tet, this message translates to:
  /// **'Email *'**
  String get authEmailLabel;

  /// No description provided for @authUsernameLabel.
  ///
  /// In tet, this message translates to:
  /// **'Naran uza-na\'in *'**
  String get authUsernameLabel;

  /// No description provided for @authPasswordMinHint.
  ///
  /// In tet, this message translates to:
  /// **'Liafuan-passe (mín. 8 karakter) *'**
  String get authPasswordMinHint;

  /// No description provided for @authRegisterButton.
  ///
  /// In tet, this message translates to:
  /// **'Rejista & Tama'**
  String get authRegisterButton;

  /// No description provided for @authRegisterLoading.
  ///
  /// In tet, this message translates to:
  /// **'Rejista hela...'**
  String get authRegisterLoading;

  /// No description provided for @authHaveAccountPrompt.
  ///
  /// In tet, this message translates to:
  /// **'Iha ona konta?'**
  String get authHaveAccountPrompt;

  /// No description provided for @authSwitchToLogin.
  ///
  /// In tet, this message translates to:
  /// **'Fila ba Tama'**
  String get authSwitchToLogin;

  /// No description provided for @authSwitchToRegister.
  ///
  /// In tet, this message translates to:
  /// **'Rejista hanesan Pasiente'**
  String get authSwitchToRegister;

  /// No description provided for @authValidationIdentifier.
  ///
  /// In tet, this message translates to:
  /// **'Email ka naran uza-na\'in obrigatóriu'**
  String get authValidationIdentifier;

  /// No description provided for @authValidationPassword.
  ///
  /// In tet, this message translates to:
  /// **'Liafuan-passe obrigatóriu'**
  String get authValidationPassword;

  /// No description provided for @authValidationEmail.
  ///
  /// In tet, this message translates to:
  /// **'Format email la validu'**
  String get authValidationEmail;

  /// No description provided for @authValidationUsername.
  ///
  /// In tet, this message translates to:
  /// **'Naran uza-na\'in 3-32 karakter (letra, szám, . _ -)'**
  String get authValidationUsername;

  /// No description provided for @authValidationFullName.
  ///
  /// In tet, this message translates to:
  /// **'Naran kompletu obrigatóriu'**
  String get authValidationFullName;

  /// No description provided for @authValidationBirthDateFuture.
  ///
  /// In tet, this message translates to:
  /// **'Data moris la bele iha futuru'**
  String get authValidationBirthDateFuture;

  /// No description provided for @authErrorInvalidCredentials.
  ///
  /// In tet, this message translates to:
  /// **'Email/uza-na\'in ka liafuan-passe sala.'**
  String get authErrorInvalidCredentials;

  /// No description provided for @authErrorConflict.
  ///
  /// In tet, this message translates to:
  /// **'Email ka naran uza-na\'in rejista ona.'**
  String get authErrorConflict;

  /// No description provided for @authErrorValidation.
  ///
  /// In tet, this message translates to:
  /// **'Dadus la validu. Verifica fali formuláriu.'**
  String get authErrorValidation;

  /// No description provided for @authErrorNetwork.
  ///
  /// In tet, this message translates to:
  /// **'La bele konekta ba servidór. Verifica koneksaun internet.'**
  String get authErrorNetwork;

  /// No description provided for @authErrorUnauthorized.
  ///
  /// In tet, this message translates to:
  /// **'Konta la iha asesu ba servisu ida-ne\'e.'**
  String get authErrorUnauthorized;

  /// No description provided for @authErrorUnknown.
  ///
  /// In tet, this message translates to:
  /// **'Iha erru bainhira prosesa autentikasaun.'**
  String get authErrorUnknown;

  /// No description provided for @authLogoutButton.
  ///
  /// In tet, this message translates to:
  /// **'Sai'**
  String get authLogoutButton;

  /// No description provided for @authLogoutConfirmTitle.
  ///
  /// In tet, this message translates to:
  /// **'Sai husi aplikasaun?'**
  String get authLogoutConfirmTitle;

  /// No description provided for @authLogoutConfirmMessage.
  ///
  /// In tet, this message translates to:
  /// **'Token sesaun sei hasai husi dispositivu no Ita tenke tama fali.'**
  String get authLogoutConfirmMessage;

  /// No description provided for @authLogoutSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Ita sai ona.'**
  String get authLogoutSuccess;

  /// No description provided for @authSplashMessage.
  ///
  /// In tet, this message translates to:
  /// **'Karega sesaun...'**
  String get authSplashMessage;

  /// No description provided for @syncStatusPending.
  ///
  /// In tet, this message translates to:
  /// **'Hein sinkronizasaun'**
  String get syncStatusPending;

  /// No description provided for @syncStatusSynced.
  ///
  /// In tet, this message translates to:
  /// **'Sinkroniza ba nuvem'**
  String get syncStatusSynced;

  /// No description provided for @syncStatusFailed.
  ///
  /// In tet, this message translates to:
  /// **'Sala sinkronizasaun'**
  String get syncStatusFailed;

  /// No description provided for @syncNow.
  ///
  /// In tet, this message translates to:
  /// **'Sinkroniza agora'**
  String get syncNow;

  /// No description provided for @syncNowSyncing.
  ///
  /// In tet, this message translates to:
  /// **'Sinkroniza hela...'**
  String get syncNowSyncing;

  /// No description provided for @syncLastSync.
  ///
  /// In tet, this message translates to:
  /// **'Sinkronizasaun ikus'**
  String get syncLastSync;

  /// No description provided for @syncOffline.
  ///
  /// In tet, this message translates to:
  /// **'Offline — alterasaun rai ona no sei haruka bainhira online.'**
  String get syncOffline;

  /// No description provided for @syncSuccess.
  ///
  /// In tet, this message translates to:
  /// **'Sinkronizasaun kompletu.'**
  String get syncSuccess;

  /// No description provided for @syncFailed.
  ///
  /// In tet, this message translates to:
  /// **'Alguns alterasaun sai falla.'**
  String get syncFailed;

  /// No description provided for @adminStatsTitle.
  ///
  /// In tet, this message translates to:
  /// **'Estatístika Pasiente'**
  String get adminStatsTitle;

  /// No description provided for @adminStatsTotalPatients.
  ///
  /// In tet, this message translates to:
  /// **'Totál Pasiente'**
  String get adminStatsTotalPatients;

  /// No description provided for @adminStatsError.
  ///
  /// In tet, this message translates to:
  /// **'Falla karega estatístika husi servidór.'**
  String get adminStatsError;

  /// No description provided for @adminStatsOffline.
  ///
  /// In tet, this message translates to:
  /// **'Hatudu kontajen pasiente lokál (offline).'**
  String get adminStatsOffline;

  /// No description provided for @adminPatientsListTitle.
  ///
  /// In tet, this message translates to:
  /// **'Pasiente Rejistadu'**
  String get adminPatientsListTitle;

  /// No description provided for @adminPatientsEmpty.
  ///
  /// In tet, this message translates to:
  /// **'Seidauk iha pasiente rejistadu.'**
  String get adminPatientsEmpty;

  /// No description provided for @profileLogout.
  ///
  /// In tet, this message translates to:
  /// **'Sai'**
  String get profileLogout;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['id', 'pt', 'tet'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'id':
      return AppLocalizationsId();
    case 'pt':
      return AppLocalizationsPt();
    case 'tet':
      return AppLocalizationsTet();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
