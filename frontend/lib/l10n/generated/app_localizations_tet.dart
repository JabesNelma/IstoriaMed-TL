// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tetum (`tet`).
class AppLocalizationsTet extends AppLocalizations {
  AppLocalizationsTet([String locale = 'tet']) : super(locale);

  @override
  String get tabHome => 'Uma';

  @override
  String get tabIstoria => 'Istória';

  @override
  String get tabNotifications => 'Notifikasaun';

  @override
  String get tabProfile => 'Perfil';

  @override
  String get loadingData => 'Karega dadus';

  @override
  String get errorTitle => 'Mosu sala ida';

  @override
  String get retry => 'Koko fali';

  @override
  String get cancel => 'Kansela';

  @override
  String get close => 'Taka';

  @override
  String get save => 'Rai';

  @override
  String get saving => 'Rai hela...';

  @override
  String get finish => 'Hotu';

  @override
  String get notRecorded => 'La rejista';

  @override
  String get notFilled => 'Seidauk hatama';

  @override
  String get unknown => 'La hatene';

  @override
  String get accessDeniedTitle => 'Asesu nense';

  @override
  String get demoIndicatorSemantics => 'Indikador modu demo';

  @override
  String get languageTitle => 'Lian';

  @override
  String get languageTet => 'Tetum';

  @override
  String get languagePt => 'Português';

  @override
  String get languageId => 'Bahasa Indonesia';

  @override
  String get rolePatient => 'Paziente';

  @override
  String get roleDoctor => 'Doutór';

  @override
  String get roleNurse => 'Enfermeiru';

  @override
  String get roleMidwife => 'Parteira';

  @override
  String get genderMale => 'Mane';

  @override
  String get genderFemale => 'Feto';

  @override
  String get genderOther => 'Seluk';

  @override
  String get genderUnknown => 'La hatene';

  @override
  String get shellPlaceholderMessage =>
      'Fundasaun aplikasaun rejistu médiku lokál offline-first.';

  @override
  String get loadingActiveAccount => 'Karega konta ativa...';

  @override
  String get activeAccountLoadError =>
      'Konta ativa fui karega husi database lokál.';

  @override
  String get noActiveAccount => 'Seidauk iha konta ativa atu hatudu.';

  @override
  String get homeSemantics => 'Pájina Uma';

  @override
  String get homeTitle => 'Uma';

  @override
  String get homeNotLoadedMessage =>
      'Konta ativa seidauk karega. Halao aplikasaun husi main atu hatudu sumáriu Uma paziente.';

  @override
  String get homeLoadingSummary => 'Karega sumáriu Uma...';

  @override
  String get homeSummaryError => 'Sumáriu Uma fui karega husi database lokál.';

  @override
  String get emergencyCardTitle => 'Karta Identidade Emerjénsia';

  @override
  String get bloodTypeLabel => 'Grupu Sangue';

  @override
  String get allergyLabel => 'Alérjia';

  @override
  String get allergyWarningTitle => 'Alerta Alérjia';

  @override
  String get allergyUnknownCaption =>
      'Seidauk iha rejistu alérjia ba konta ida ne\'e.';

  @override
  String get allergyNoneCaption => 'Laiha alérjia ne\'ebé rejista.';

  @override
  String get allergyRecordedCaption => 'Verifika alérjia antes fó ai-moruk.';

  @override
  String allergyPanelSemantics(String heading, String value, String caption) {
    return '$heading: $value. $caption';
  }

  @override
  String get medScheduleTitle => 'Oráriu Ai-moruk Ohin';

  @override
  String get medScheduleAllDone => 'Notifikasaun ai-moruk ohin hotu ona.';

  @override
  String get medScheduleEmpty => 'Laiha oráriu ai-moruk ohin.';

  @override
  String get nextCheckupTitle => 'Oráriu Konsulta Tuir';

  @override
  String get nextCheckupEmpty => 'Seidauk iha oráriu konsulta tuir.';

  @override
  String get istoriaSemantics => 'Pájina Istória';

  @override
  String get istoriaTitle => 'Istória';

  @override
  String get istoriaNotLoadedMessage =>
      'Konta ativa seidauk karega. Halao aplikasaun husi main atu hatudu riwayat pemeriksaan pesoál.';

  @override
  String get istoriaLoading => 'Karega riwayat pemeriksaan...';

  @override
  String get istoriaError =>
      'Riwayat pemeriksaan fui karega husi database lokál.';

  @override
  String get istoriaEmptyTitle => 'Seidauk iha riwayat pemeriksaan';

  @override
  String get istoriaEmptyMessage =>
      'Pemeriksaan ne\'ebé rejista ba konta ida ne\'e sei mosu iha ne\'e husi foun liu to\'o tuan liu.';

  @override
  String get istoriaSelfTitle => 'Istória Pesoál';

  @override
  String istoriaCount(int count) {
    return '$count pemeriksaan • foun liu to\'o tuan liu';
  }

  @override
  String get istoriaActiveOnly => 'Só pemeriksaan husi konta ativa mak hatudu.';

  @override
  String get istoriaDetailTitle => 'Detalle Pemeriksaan';

  @override
  String get istoriaRecordCardTitle => 'Rejistu Pemeriksaan';

  @override
  String get istoriaRecordDemoNote => 'Dadus simulasaun (DEMO) — lee de\'it.';

  @override
  String get fieldDate => 'Data';

  @override
  String get fieldFacility => 'Fasilidade';

  @override
  String get fieldExaminer => 'Eksaminadór';

  @override
  String get fieldChiefComplaint => 'Keluhan Utama';

  @override
  String get fieldSystolic => 'Presão Sangue Sistólika';

  @override
  String get fieldDiastolic => 'Presão Sangue Diastólika';

  @override
  String get fieldTemperature => 'Temperatura Isin';

  @override
  String get fieldWeight => 'Pezu Isin';

  @override
  String get fieldPulse => 'Batida Fuan';

  @override
  String get fieldDiagnosis => 'Diagnóstiku';

  @override
  String get fieldTreatmentPlan => 'Planu Tratamentu';

  @override
  String get fieldNextCheckup => 'Konsulta Tuir';

  @override
  String get medicationsTitle => 'Ai-moruk / Reseita';

  @override
  String get istoriaReadOnlyNote =>
      'Rejistu pemeriksaan lee de\'it. Metadadu eksaminadór no konteúdu SOAP la bele troka ka hamoos husi ekrãn ida ne\'e.';

  @override
  String prescriptionDosage(String dosage) {
    return 'Dose/regra uza: $dosage';
  }

  @override
  String prescriptionFrequency(String frequency) {
    return 'Frequénsia: $frequency';
  }

  @override
  String prescriptionDuration(String duration) {
    return 'Durasaun: $duration';
  }

  @override
  String prescriptionReminderTimes(String times) {
    return 'Oras notifikasaun: $times';
  }

  @override
  String frequencyPerDay(int count) {
    return '$count dala iha loron ida';
  }

  @override
  String durationDays(int count) {
    return '$count loron';
  }

  @override
  String istoriaDiagnosisLine(String diagnosis) {
    return 'Diagnóstiku: $diagnosis';
  }

  @override
  String istoriaMedicationLine(String medications) {
    return 'Ai-moruk: $medications';
  }

  @override
  String istoriaExaminerLine(String name, String role) {
    return 'Eksaminadór: $name ($role)';
  }

  @override
  String get openExamDetailSemantics => 'Loke detalle pemeriksaan';

  @override
  String get notificationsSemantics => 'Pájina Notifikasaun';

  @override
  String get notificationsHeaderTitle => 'Notifikasaun & Lembretes';

  @override
  String get notificationsNotLoadedMessage =>
      'Konta ativa seidauk karega. Halao aplikasaun husi main atu hatudu notifikasaun iha aplikasaun.';

  @override
  String get notificationsLoading => 'Karega notifikasaun...';

  @override
  String get notificationsError =>
      'Notifikasaun fui karega husi database lokál.';

  @override
  String get notificationsEmptyTitle => 'Seidauk iha notifikasaun';

  @override
  String get notificationsEmptyMessage =>
      'Notifikasaun iha aplikasaun (la\'ós push notification) ba ai-moruk no oráriu konsulta sei mosu iha ne\'e hafoin reseita ka oráriu konsulta rejista.';

  @override
  String notificationsSummary(int pending, int completed) {
    return '$pending seidauk hotu • $completed hotu';
  }

  @override
  String get notificationsInAppNotice =>
      'Notifikasaun iha aplikasaun, la\'ós push notification. Notifikasaun ne\'ebé liu ona la marka hotu automatikamente.';

  @override
  String get notificationTypeMedication => 'Notifikasaun Ai-moruk';

  @override
  String get notificationTypeCheckup => 'Notifikasaun Konsulta';

  @override
  String get notificationStatusCompleted => 'Hotu';

  @override
  String get notificationStatusPending => 'Seidauk hotu';

  @override
  String notificationCompletedAt(String value) {
    return 'Hotu iha $value';
  }

  @override
  String get markTaken => 'Uza ona';

  @override
  String get markTakenSuccess => 'Notifikasaun ai-moruk marka ona uza.';

  @override
  String get markTakenError =>
      'Fui atu atualiza status notifikasaun. Koko fali.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileNotLoadedMessage =>
      'Konta ativa seidauk karega. Halao aplikasaun husi main atu hatudu perfil demo.';

  @override
  String get profileQrButton => 'QR Code';

  @override
  String get profileFingerprintButton => 'Impressaun Fuan';

  @override
  String get profileRoleSummaryPatient =>
      'Fitur paziente: perfil, istória pesoál, no notifikasaun.';

  @override
  String get profileRoleSummaryDoctor =>
      'Profesionál saúde: fitur paziente + pemeriksaan, SOAP, no reseita.';

  @override
  String get profileRoleSummaryNurse =>
      'Profesionál saúde: fitur paziente + pemeriksaan ho S/O.';

  @override
  String get profileRoleSummaryMidwife =>
      'Profesionál saúde: fitur paziente + pemeriksaan ho S/O.';

  @override
  String get profileRoleSwitcherTitle => 'Troka Role (SIMULASAUN)';

  @override
  String profileRoleSwitcherNotice(String role) {
    return 'Só iha build debug/demo. Role ativa agora: $role.';
  }

  @override
  String get profileRoleSwitcherButton => 'Troka Konta Demo';

  @override
  String roleSwitchSuccess(String role) {
    return 'Konta demo ativa: $role';
  }

  @override
  String get roleSwitchError => 'Fui troka konta demo. Koko fali.';

  @override
  String get profileDemoResetTitle => 'Reset Dadus Demo (SIMULASAUN)';

  @override
  String get profileDemoResetNotice =>
      'Só iha build debug/demo. Dadus lokál hotu sei troka ho dadus seed fiktu.';

  @override
  String get profileDemoResetButton => 'Reset Dadus Demo';

  @override
  String get demoResetConfirmTitle => 'Reset dadus demo?';

  @override
  String get demoResetConfirmMessage =>
      'Dadus pasíente, pemeriksaan, reseita, notifikasaun, no preferénsia lokál sei apaga no troka ho seed demo fiktu. Aksaun ida ne\'e la bele undo.';

  @override
  String get demoResetConfirmAction => 'Reset';

  @override
  String get demoResetSuccess => 'Dadus demo reset ona ba seed fiktu.';

  @override
  String get demoResetError => 'Falha reset dadus demo. Koko fali.';

  @override
  String get demoResetInProgress => 'Reset dadus demo...';

  @override
  String get profileHistoryTitle => 'Sumáriu Riwayat Médiku';

  @override
  String get profileHistoryLoading => 'Karega sumáriu riwayat...';

  @override
  String get profileHistoryError => 'Sumáriu riwayat fui karega.';

  @override
  String get profileHistoryEmpty =>
      'Seidauk iha riwayat pemeriksaan ba konta ida ne\'e.';

  @override
  String profileHistoryCount(int count) {
    return '$count pemeriksaan rejistu';
  }

  @override
  String profileHistoryLast(String dateTime) {
    return 'Ikliu: $dateTime';
  }

  @override
  String get profileViewIstoria => 'Haree Istória';

  @override
  String get profileCoverSemantics => 'Imajen kapa perfil placeholder lokál';

  @override
  String get profileAvatarSemantics => 'Foto perfil placeholder lokál';

  @override
  String roleBadgeSemantics(String role) {
    return 'Badge role $role';
  }

  @override
  String get qrDialogTitle => 'QR Identidade';

  @override
  String get qrDialogNote =>
      'Só iha identifier demo random la-sensítivu. La\'ós inklui naran, data moris, alérjia, diagnóstiku, ka dadus saúde seluk.';

  @override
  String get qrSemantics => 'QR identifier demo la-sensítivu';

  @override
  String get fingerprintDialogTitle => 'Verifikasaun Impressaun Fuan';

  @override
  String get fingerprintSimulationNote =>
      'Uza sensor impressaun fuan aparelhu. Imajen/template biometriku la rai; só token dummy ne\'ebé mapa ba paziente demo. Fallback simulasaun disponível ho label SIMULASAUN.';

  @override
  String get runningSimulation => 'Halao simulasaun...';

  @override
  String get runSimulation => 'Halao Simulasaun';

  @override
  String get simulationFailed => 'Simulasaun fui halao. Koko fali.';

  @override
  String get repeatSimulation => 'Repete Simulasaun';

  @override
  String get noDemoPatientMatch =>
      'Laiha paziente demo ne\'ebé koresponde ho simulasaun ida ne\'e.';

  @override
  String get matchedDemoPatient => 'Koresponde ho paziente demo:';

  @override
  String get simulationStatusDummy =>
      'Status: SIMULASAUN (dummy, la\'ós identidade ofisiál)';

  @override
  String get roleSwitcherDialogTitle => 'Troka Role';

  @override
  String get roleSwitcherDialogNote =>
      'SIMULASAUN — hili role sei troka konta ativa ba konta dummy role ne\'e. Role konta la troka.';

  @override
  String get roleSelectionTitle => 'Hili Role Demo';

  @override
  String get roleSelectionSubtitle =>
      'Halao aplikasaun ho konta dummy ba role ne\'ebé hili.';

  @override
  String get roleSelectionDemoLabel => 'DEMO / SIMULASAUN';

  @override
  String get roleSelectionDemoNote =>
      'SIMULASAUN — Dadus no konta hotu fiktu. Hili role sei troka konta ativa ba akun dummy role ne\'e; role konta la troka.';

  @override
  String get roleSelectionContinue => 'Kontinua';

  @override
  String get roleSelectionContinuing => 'Halo konta ativa...';

  @override
  String get roleSelectionError => 'Fui troka konta demo. Koko fali.';

  @override
  String roleSelectionOptionSemantics(String role, String summary) {
    return '$role: $summary';
  }

  @override
  String roleSelectionSelectedSemantics(String role) {
    return 'Role $role hili';
  }

  @override
  String get biodataTitle => 'Biodata';

  @override
  String get biodataFullName => 'Naran kompletu';

  @override
  String get biodataBirthDate => 'Data moris';

  @override
  String get biodataGender => 'Jéneru';

  @override
  String get biodataMunicipality => 'Município';

  @override
  String get biodataPostu => 'Postu';

  @override
  String get biodataSuco => 'Suco';

  @override
  String get biodataAldeia => 'Aldeia';

  @override
  String get biodataPhone => 'Númeru telefone';

  @override
  String get patientSearchTitle => 'Pemeriksaan Paziente';

  @override
  String get examinationTitle => 'Pemeriksaan Paziente';

  @override
  String get examinationDeniedMessage =>
      'Pemeriksaan paziente só disponível ba doutór, enfermeiru, no parteira.';

  @override
  String get patientSearchDeniedMessage =>
      'Flow pemeriksaan paziente só disponível ba doutór, enfermeiru, no parteira.';

  @override
  String get simulatedBiometricTitle => 'Identifikasaun Impressaun Fuan';

  @override
  String get simulatedBiometricNote =>
      'Uza sensor impressaun fuan aparelhu. Se la disponível, fallback SIMULASAUN sei hili paziente demo ne\'ebé mapa. Imajen/template biometriku la rai.';

  @override
  String get biometricDialogTitle => 'Verifikasaun Impressaun Fuan';

  @override
  String get biometricRunButton => 'Halao Simulasaun (SIMULASAUN)';

  @override
  String get biometricSelectedTitle => 'Paziente demo hili:';

  @override
  String get biometricNoMapped =>
      'La iha paziente demo ne\'ebé mapa ba token ne\'e.';

  @override
  String get openExamination => 'Loke Pemeriksaan';

  @override
  String get patientSearchIntro =>
      'Buka paziente bazeia ba parte naran, tinan moris, ka data moris. Dadus só husi database lokál aparelhu.';

  @override
  String get patientSearchNameLabel => 'Naran paziente';

  @override
  String get patientSearchNameHint => 'Taka parte naran';

  @override
  String get patientSearchBirthYearLabel => 'Tinan moris';

  @override
  String get patientSearchBirthYearHint => 'ez: 1998';

  @override
  String get patientSearchBirthDateLabel => 'Data moris';

  @override
  String get pickBirthDate => 'Hili data moris';

  @override
  String get patientSearchSubmit => 'Buka Paziente';

  @override
  String get patientSearchReset => 'Reset';

  @override
  String get patientSearchRegister => 'Rejista Paziente Foun';

  @override
  String get patientSearchError =>
      'Buka paziente fui hetan husi database lokál.';

  @override
  String get patientSearchEmpty =>
      'Laiha paziente ne\'ebé koresponde ho buka ka filtrus.';

  @override
  String patientSearchCount(int count) {
    return '$count paziente hetan';
  }

  @override
  String get patientSearchAmbiguous =>
      'Paziente barak koresponde. Hili rezultadu ida eksplisitamente atu paziente ne\'ebé examina la ambígu.';

  @override
  String patientResultBirth(String date) {
    return 'Moris: $date';
  }

  @override
  String patientResultGender(String gender) {
    return 'Jéneru: $gender';
  }

  @override
  String patientResultId(String id) {
    return 'ID: $id';
  }

  @override
  String newPatientRegistered(String name) {
    return 'Paziente foun rejista ho susesu: $name';
  }

  @override
  String get registrationTitle => 'Rejista Paziente Foun';

  @override
  String get registrationDeniedMessage =>
      'Rejistu paziente foun só disponível ba doutór, enfermeiru, no parteira.';

  @override
  String get registrationIntro =>
      'Rejista paziente foun. Naran kompletu no data moris obrigatóriu. Númeru telefone opsionál atu paziente laiha telefone bele rejista.';

  @override
  String get registrationNameLabel => 'Naran kompletu *';

  @override
  String get registrationNameHint => 'Naran paziente';

  @override
  String get registrationGenderLabel => 'Jéneru (opsionál)';

  @override
  String get registrationBloodTypeLabel => 'Grupu sangue (opsionál)';

  @override
  String get registrationPhoneLabel => 'Númeru telefone (opsionál)';

  @override
  String get registrationPhoneHint => 'Bele husik mamuk';

  @override
  String get registrationAllergiesLabel => 'Alérjia (opsionál)';

  @override
  String get registrationMunicipalityLabel => 'Município (opsionál)';

  @override
  String get registrationPostuLabel => 'Postu (opsionál)';

  @override
  String get registrationSucoLabel => 'Suco (opsionál)';

  @override
  String get registrationAldeiaLabel => 'Aldeia (opsionál)';

  @override
  String get registrationSave => 'Rai Paziente';

  @override
  String get registrationSaving => 'Rai hela...';

  @override
  String get registrationSavedTitle => 'Paziente rejista ho susesu';

  @override
  String get registrationDuplicateTitle => 'Posibilidade duplikasaun paziente';

  @override
  String get registrationDuplicateMessage =>
      'Paziente ho naran no data moris hanesan rejista ona. Verifika fali atu evita duplikasaun. Dadus la junta automatikamente.';

  @override
  String get registrationDuplicateContinue => 'Rai Nafatin';

  @override
  String get registrationDone => 'Hotu';

  @override
  String get registrationSubmitError =>
      'Paziente fui rai ba database lokál. Verifika dadus no koko fali.';

  @override
  String registrationRoleLine(String role) {
    return 'Role: $role';
  }

  @override
  String registrationPhoneLine(String phone) {
    return 'Telefone: $phone';
  }

  @override
  String get registrationSavedLocal => 'Dadus rai iha database lokál aparelhu.';

  @override
  String get examinationPatientCardTitle => 'Paziente ne\'ebé examina';

  @override
  String get examinationSessionTitle => 'Sesaun pemeriksaan';

  @override
  String examinationActiveAccount(String name, String id) {
    return 'Konta ativa: $name ($id)';
  }

  @override
  String get examinationSessionNote =>
      'Paziente ne\'ebé examina hili ketak no la troka konta ativa. Tab pesoál sei hatudu dadus konta ativa nafatin.';

  @override
  String get preExamSectionTitle => 'Sumáriu antes pemeriksaan';

  @override
  String get preExamAllergyWarningTitle => 'Alerta alérjia';

  @override
  String get preExamAllergyUnknownTitle => 'Alérjia seidauk hatene';

  @override
  String get preExamAllergyUnknownMessage =>
      'Dadus alérjia paziente seidauk hatama. Status ida ne\'e la hanesan ho \'laiha alérjia\'.';

  @override
  String get preExamAllergyNoneTitle => 'Laiha alérjia ne\'ebé hatene';

  @override
  String get preExamPriorExaminersTitle => 'Eksaminadór anterior';

  @override
  String get preExamPriorExaminersEmpty =>
      'Seidauk iha eksaminadór anterior ba paziente ida ne\'e.';

  @override
  String get preExamHistoryTitle => 'Riwayat pemeriksaan anterior';

  @override
  String get preExamHistoryEmpty =>
      'Seidauk iha riwayat pemeriksaan anterior ba paziente ida ne\'e.';

  @override
  String get preExamSummaryLoadError =>
      'Sumáriu riwayat fui karega husi database lokál.';

  @override
  String preExamLastExaminer(String date) {
    return 'Ikliu: $date';
  }

  @override
  String preExamHistoryComplaint(String value) {
    return 'Keluhan: $value';
  }

  @override
  String preExamHistoryExaminer(String name, String role) {
    return 'Eksaminadór: $name ($role)';
  }

  @override
  String preExamAllergySemantics(String text) {
    return 'Alerta alérjia: $text';
  }

  @override
  String get soapSectionTitle => 'Formuláriu SOAP';

  @override
  String get soapStageTitle =>
      'Etapa 2: Subjective, Objective, Assessment & Plan';

  @override
  String get soapStageNote =>
      'Hatama keluhan utama no sinais vitál. Diagnóstiku, reseita, no data konsulta só doutór mak bele hatama. Verifika fali antes rai pemeriksaan.';

  @override
  String get soapSectionSubjective => 'S — Subjective';

  @override
  String get soapSectionObjective => 'O — Objective';

  @override
  String get soapSectionAssessment => 'A — Assessment';

  @override
  String get soapSectionPlan => 'P — Plan';

  @override
  String get soapAssessmentQuickTitle => 'Diagnóstiku lalais';

  @override
  String get soapAssessmentQuickHint => 'Hili ida se apropriadu (opsionál).';

  @override
  String get soapFreeDiagnosisLabel => 'Diagnóstiku livre (opsionál)';

  @override
  String get soapFreeDiagnosisHint => 'ez: Gastroenterite akuta';

  @override
  String get soapPlanNoteLabel => 'Nota planu (opsionál)';

  @override
  String get soapPlanNoteHint => 'ez: Deskansa, konsulta 3 loron';

  @override
  String get soapPrescriptionsTitle => 'Reseita';

  @override
  String get soapPrescriptionsEmptyNote =>
      'Seidauk iha reseita. Hatama item reseita ida ka husik mamuk.';

  @override
  String get soapPrescriptionItemTitle => 'Reseita';

  @override
  String get soapMedicineNameLabel => 'Naran ai-moruk *';

  @override
  String get soapDosageLabel => 'Dose/regra uza *';

  @override
  String get soapFrequencyLabel => 'Frequénsia ba loron *';

  @override
  String get soapDurationLabel => 'Durasaun (loron) *';

  @override
  String get soapReminderTimesLabel =>
      'Oras notifikasaun (HH:mm, separa ho vírgula, opsionál)';

  @override
  String get soapReminderTimesHint => 'ez: 08:00, 20:00';

  @override
  String get soapAddPrescription => 'Hatama reseita';

  @override
  String get soapRemovePrescription => 'Hamoos reseita';

  @override
  String get soapNextCheckupLabel => 'Data konsulta (opsionál)';

  @override
  String get soapNextCheckupHint => 'YYYY-MM-DD';

  @override
  String get soapPickNextCheckup => 'Hili data konsulta';

  @override
  String get soapAppointmentSection => 'Data konsulta';

  @override
  String get soapRoleRestrictedTitle => 'Asesu A/P limitadu';

  @override
  String get soapRoleRestrictedMessage =>
      'Parte Assessment (A), Plan (P), reseita, no data konsulta só doutór mak bele hatama. Enfermeiru no parteira hatama S/O de\'it.';

  @override
  String get soapSummaryDiagnosis => 'Diagnóstiku';

  @override
  String get soapSummaryPlanNote => 'Nota planu';

  @override
  String get soapSummaryPrescriptions => 'Reseita';

  @override
  String get soapSummaryPrescriptionEmpty => 'Seidauk hatama';

  @override
  String get soapSummaryNextCheckup => 'Data konsulta';

  @override
  String get soapComplaintLabel => 'Keluhan utama *';

  @override
  String get soapComplaintHint => 'ez: Keluhan utama paziente';

  @override
  String get soapComplaintDetailLabel => 'Deskrisaun adisionál (opsionál)';

  @override
  String get soapSystolicLabel => 'Presão sangue sistólika (mmHg)';

  @override
  String get soapDiastolicLabel => 'Presão sangue diastólika (mmHg)';

  @override
  String get soapTemperatureLabel => 'Temperatura isin (°C)';

  @override
  String get soapWeightLabel => 'Pezu isin (kg)';

  @override
  String get soapPulseLabel => 'Batida fuan (bpm)';

  @override
  String get soapOptionalHint => 'Opsionál — bele husik mamuk';

  @override
  String get soapVitalsNote =>
      'Sinais vitál hotu opsionál. Hatama de\'it ne\'ebé sukat.';

  @override
  String get soapSubmitButton => 'Valida Formuláriu SOAP';

  @override
  String get soapValidatedTitle => 'Input SOAP valida';

  @override
  String get soapValidatedStageNote =>
      'Valor valida ona no prontu atu rai ba rejistu médiku.';

  @override
  String get soapSaveButton => 'Rai Pemeriksaan';

  @override
  String get soapSavingButton => 'Rai hela...';

  @override
  String get soapSaveSuccess => 'Pemeriksaan rai ho susesu ba rejistu médiku.';

  @override
  String get soapSaveImmutableNote =>
      'Rejistu pemeriksaan no metadadu eksaminadór la bele edita ka hamoos.';

  @override
  String get soapSaveError =>
      'Pemeriksaan fui rai. Laiha dadus rai; koko fali.';

  @override
  String get soapExtremeDialogTitle => 'Konfirmasaun valor ekstremu';

  @override
  String get soapExtremeDialogMessage =>
      'Valor balun iha liur intervalu input ne\'ebé razoável. Verifika fali antes kontinua. Valor la koregi automatikamente.';

  @override
  String get soapExtremeCancel => 'Verifika Fali';

  @override
  String get soapExtremeConfirm => 'Kontinua Nafatin';

  @override
  String get soapFieldSystolic => 'Presão sangue sistólika';

  @override
  String get soapFieldDiastolic => 'Presão sangue diastólika';

  @override
  String get soapFieldTemperature => 'Temperatura isin';

  @override
  String get soapFieldWeight => 'Pezu isin';

  @override
  String get soapFieldPulse => 'Batida fuan';

  @override
  String soapExtremeWarning(
    String field,
    String value,
    String unit,
    String min,
    String max,
  ) {
    return '$field ($value $unit) iha liur intervalu razoável $min–$max $unit.';
  }

  @override
  String get soapSummaryComplaint => 'Keluhan utama';

  @override
  String get soapSummaryDetail => 'Deskrisaun adisionál';

  @override
  String get soapSummaryBloodPressure => 'Presão sangue';

  @override
  String get soapSummaryTemperature => 'Temperatura isin';

  @override
  String get soapSummaryWeight => 'Pezu isin';

  @override
  String get soapSummaryPulse => 'Batida fuan';

  @override
  String soapPrescriptionSummary(
    String medicine,
    String dosage,
    int frequency,
    int duration,
  ) {
    return '$medicine ($dosage, ${frequency}x/loron, $duration loron)';
  }

  @override
  String get validationNameRequired => 'Naran kompletu obrigatóriu';

  @override
  String get validationBirthGroup => 'Data moris obrigatóriu';

  @override
  String get validationBirthInvalid => 'Data moris la valida';

  @override
  String get validationBirthFuture => 'Data moris la bele iha futuru';

  @override
  String get validationDateFormat => 'Formatu data tenke YYYY-MM-DD';

  @override
  String get validationYearFormat => 'Tinan moris tenke 4 dígitu (1900–2200)';

  @override
  String get validationYearRange => 'Tinan moris tenke iha 1900 no 2200';

  @override
  String get validationDateControlInvalid => 'Data konsulta la valida';

  @override
  String get validationDateControlPast =>
      'Data konsulta la bele antes data pemeriksaan';

  @override
  String get validationDateFormatCheckup =>
      'Formatu data tenke YYYY-MM-DD (ez: 2026-12-31)';

  @override
  String get validationQuickDiagnosisUnknown =>
      'Eskolla diagnóstiku lalais la rekese';

  @override
  String get validationMedicineRequired => 'Naran ai-moruk obrigatóriu';

  @override
  String get validationDosageRequired => 'Dose/regra uza obrigatóriu';

  @override
  String get validationFrequencyRequired => 'Frequénsia ba loron obrigatória';

  @override
  String get validationDurationRequired => 'Durasaun loron obrigatória';

  @override
  String get validationReminderFormat =>
      'Oras notifikasaun tenke formatu HH:mm (ez: 08:00, 20:00)';

  @override
  String get validationNumberInvalid => 'Hatama númeru ne\'ebé valida';

  @override
  String get validationNumberNegative => 'Valor la bele negativu';

  @override
  String get validationNumberPositive => 'Valor tenke liu 0';

  @override
  String get validationNumberWhole => 'Tenke númeru inteiru';

  @override
  String get validationComplaintRequired => 'Keluhan utama obrigatóriu';

  @override
  String get unitBloodPressure => 'mmHg';

  @override
  String get unitTemperature => '°C';

  @override
  String get unitWeight => 'kg';

  @override
  String get unitPulse => 'bpm';

  @override
  String get unsavedChangesTitle => 'Mudansa seidauk rai';

  @override
  String get unsavedChangesMessage =>
      'Iha mudansa ne\'ebé seidauk rai. Diferente sai la rai?';

  @override
  String get unsavedChangesStay => 'Nafatin iha ne\'e';

  @override
  String get unsavedChangesDiscard => 'Sai la rai';

  @override
  String patientResultOpenSemantics(String name) {
    return 'Loke pemeriksaan ba $name';
  }

  @override
  String notificationCompleteSemantics(String title) {
    return 'Marka $title ona uza';
  }

  @override
  String get loadingPatientSearch => 'Buka paziente...';

  @override
  String get loadingPreExamSummary => 'Karega sumáriu antes pemeriksaan...';

  @override
  String get settingsTitle => 'Konfigurasaun';

  @override
  String get settingsSubtitle =>
      'Atur preferénsia aplikasaun lokál. Mudansa lian aplika kedas.';

  @override
  String get biometricPromptReason => 'Autentika atu identifika pasiente demo';

  @override
  String get biometricRealNote =>
      'Uza sensor impressaun fuan aparelhu. Imajen/template biometriku la rai; só token dummy ne\'ebé mapa ba paziente demo. Fallback simulasaun disponível ho label SIMULASAUN.';

  @override
  String get biometricVerifyButton => 'Verifika Impressaun Fuan';

  @override
  String get biometricVerifying => 'Verifika impressaun fuan...';

  @override
  String get biometricAuthFailed =>
      'Verifikasaun impressaun fuan falla. Koko fali ka uza simulasaun.';

  @override
  String get biometricAuthCancelled => 'Verifikasaun impressaun fuan kancela.';

  @override
  String get biometricAuthUnavailable =>
      'Aparelhu ne\'e la suporta biometriku ka plugin la disponível.';

  @override
  String get biometricAuthNotEnrolled =>
      'Seidauk iha impressaun fuan rejistadu iha aparelhu.';

  @override
  String get biometricAuthLockedOut =>
      'Biometriku tama tempu naruk tanba tentativa barak. Koko fali depois.';

  @override
  String get biometricAuthError =>
      'Erru iha verifikasaun biometriku. Koko fali ka uza simulasaun.';

  @override
  String get biometricFallbackHint =>
      'Se aparelhu/emulator la suporta impressaun fuan, uza simulasaun ho label SIMULASAUN.';

  @override
  String get roleAdmin => 'Administrador Ospitál';

  @override
  String get profileRoleSummaryAdmin =>
      'Operasaun ospitál: rejista paziente, estoke ai-moruk, oráriu doutór, no konsulta ohin.';

  @override
  String get roleSelectionNoAccount =>
      'Seidauk iha konta ba role ida ne\'e. Rejista paziente liu husi role Administrador.';

  @override
  String get adminTabOverview => 'Operasaun';

  @override
  String get adminTabConsultations => 'Konsulta Ohin';

  @override
  String get adminTabStock => 'Estoke Ai-moruk';

  @override
  String get adminTabSchedules => 'Oráriu Doutór';

  @override
  String get adminOverviewTitle => 'Operasaun Admin';

  @override
  String get adminOverviewSubtitle =>
      'Jere rejistu paziente no operasaun ospitál. Admin la hakerek rekam médiku ka SOAP.';

  @override
  String get adminOverviewRegisterTitle => 'Rejista Paziente Foun';

  @override
  String get adminOverviewRegisterDescription =>
      'Hatama paziente foun ba database lokál, inklui paziente la iha telefone.';

  @override
  String get adminOverviewRegisterButton => 'Rejista Paziente';

  @override
  String get adminOverviewPatientsNote =>
      'Iha instalasaun foun, dadus paziente hahu mamuk. Rejista paziente liu husi butaun leten.';

  @override
  String get adminOverviewConsultationsNote =>
      'Konsulta ohin: hare de\'it rekam médiku ne\'ebé kria ohin.';

  @override
  String get adminOverviewStockNote =>
      'Estoke ai-moruk: aumenta, edita, ka hamenus estoke no haree indikador stok menipis.';

  @override
  String get adminOverviewSchedulesNote =>
      'Oráriu doutór: hatama oráriu no marka hadir ka la hadir.';

  @override
  String get adminConsultationsTitle => 'Konsulta Ohin';

  @override
  String get adminConsultationsSubtitle =>
      'Lista konsulta ne\'ebé rejista ohin (data lokál). Hare de\'it — admin la bele muda ka hamoos rekam médiku.';

  @override
  String get adminConsultationsLoading => 'Karega konsulta ohin...';

  @override
  String get adminConsultationsError =>
      'Konsulta ohin fui karega husi database lokál.';

  @override
  String get adminConsultationsEmptyTitle => 'Seidauk iha konsulta ohin';

  @override
  String get adminConsultationsEmptyMessage =>
      'Rekam médiku ne\'ebé kria ohin sei mosu iha ne\'e.';

  @override
  String adminConsultationsCount(int count) {
    return '$count konsulta ohin';
  }

  @override
  String get adminConsultationPatientLabel => 'Paziente';

  @override
  String get adminConsultationExaminerLabel => 'Doutór/Pemeriksa';

  @override
  String get adminConsultationTimeLabel => 'Oras';

  @override
  String get adminConsultationComplaintLabel => 'Keluhan';

  @override
  String get adminConsultationDiagnosisLabel => 'Diagnóstiku';

  @override
  String get adminConsultationFacilityLabel => 'Fasilidade';

  @override
  String adminConsultationsDateLabel(String date) {
    return 'Data ohin: $date';
  }

  @override
  String get adminStockTitle => 'Estoke Ai-moruk';

  @override
  String get adminStockSubtitle =>
      'Jere estoke ai-moruk ospitál no haree indikador stok menipis.';

  @override
  String get adminStockLoading => 'Karega estoke ai-moruk...';

  @override
  String get adminStockError =>
      'Estoke ai-moruk fui karega husi database lokál.';

  @override
  String get adminStockEmptyTitle => 'Seidauk iha estoke ai-moruk';

  @override
  String get adminStockEmptyMessage =>
      'Hatama ai-moruk foun atu hahu jere estoke.';

  @override
  String get adminStockAddButton => 'Aumenta Ai-moruk';

  @override
  String get adminStockAddSemantics => 'Aumenta ai-moruk foun';

  @override
  String get adminStockDialogAddTitle => 'Aumenta Ai-moruk';

  @override
  String get adminStockDialogEditTitle => 'Edita Ai-moruk';

  @override
  String get adminStockNameLabel => 'Naran ai-moruk *';

  @override
  String get adminStockNameHint => 'Ez: Paracetamol';

  @override
  String get adminStockQuantityLabel => 'Kuantidade stok *';

  @override
  String get adminStockUnitLabel => 'Unidade *';

  @override
  String get adminStockUnitHint => 'Ez: tablete, frasku';

  @override
  String get adminStockMinimumLabel => 'Batas mínimu *';

  @override
  String get adminStockSave => 'Rai';

  @override
  String get adminStockLowBadge => 'Stok menipis';

  @override
  String get adminStockNormalBadge => 'Stok seguru';

  @override
  String adminStockQuantityValue(int quantity, String unit) {
    return '$quantity $unit';
  }

  @override
  String adminStockMinimumValue(int minimum, String unit) {
    return 'Mín. $minimum $unit';
  }

  @override
  String get adminStockIncrease => 'Aumenta stok';

  @override
  String get adminStockDecrease => 'Hamenus stok';

  @override
  String get adminStockEdit => 'Edita ai-moruk';

  @override
  String get adminStockDelete => 'Hamoos ai-moruk';

  @override
  String adminStockIncreaseSemantics(String name) {
    return 'Aumenta stok $name';
  }

  @override
  String adminStockDecreaseSemantics(String name) {
    return 'Hamenus stok $name';
  }

  @override
  String adminStockEditSemantics(String name) {
    return 'Edita ai-moruk $name';
  }

  @override
  String adminStockDeleteSemantics(String name) {
    return 'Hamoos ai-moruk $name';
  }

  @override
  String get adminStockDeleteTitle => 'Hamoos ai-moruk?';

  @override
  String adminStockDeleteMessage(String name) {
    return 'Ai-moruk $name sei hamoos husi estoke. Asaun ida ne\'e la bele fila fali.';
  }

  @override
  String get adminStockDeleteConfirm => 'Hamoos';

  @override
  String get adminStockValidationName => 'Naran ai-moruk obrigatóriu';

  @override
  String get adminStockValidationQuantity =>
      'Kuantidade tenke númeru inteiru 0 ka liu';

  @override
  String get adminStockValidationUnit => 'Unidade obrigatória';

  @override
  String get adminStockValidationMinimum =>
      'Batas mínimu tenke númeru inteiru 0 ka liu';

  @override
  String get adminStockSaveError => 'Estoke fui rai ba database lokál.';

  @override
  String get adminStockDeleteError => 'Estoke fui hamoos husi database lokál.';

  @override
  String get adminStockAdjustError => 'Kuantidade estoke fui muda.';

  @override
  String adminStockCreatedSuccess(String name) {
    return 'Ai-moruk $name rai ona.';
  }

  @override
  String adminStockUpdatedSuccess(String name) {
    return 'Ai-moruk $name update ona.';
  }

  @override
  String adminStockDeletedSuccess(String name) {
    return 'Ai-moruk $name hamoos ona.';
  }

  @override
  String get adminStockInsufficientMessage => 'Stok la naton atu hamenus.';

  @override
  String get adminSchedulesTitle => 'Oráriu Doutór';

  @override
  String get adminSchedulesSubtitle =>
      'Jere oráriu no hadir doutór. Filtra data no oras atu haree doutór ne\'ebé serbisu ka la hadir.';

  @override
  String get adminSchedulesFilterTitle => 'Filtra data no oras';

  @override
  String get adminSchedulesDateLabel => 'Data';

  @override
  String get adminSchedulesTimeLabel => 'Oras';

  @override
  String get adminSchedulesPickDate => 'Hili data oráriu';

  @override
  String get adminSchedulesPickTime => 'Hili oras filtru';

  @override
  String get adminSchedulesLoading => 'Karega oráriu doutór...';

  @override
  String get adminSchedulesError =>
      'Oráriu doutór fui karega husi database lokál.';

  @override
  String get adminSchedulesEmptyTitle => 'Laiha oráriu doutór';

  @override
  String get adminSchedulesEmptyMessage =>
      'Seidauk iha oráriu doutór ba data no oras ne\'e.';

  @override
  String adminSchedulesCount(int count) {
    return '$count oráriu';
  }

  @override
  String adminSchedulesListHeading(String date, String time) {
    return 'Oráriu ativu $date oras $time';
  }

  @override
  String get adminSchedulesAddButton => 'Aumenta Oráriu';

  @override
  String get adminSchedulesDialogAddTitle => 'Aumenta Oráriu Doutór';

  @override
  String get adminSchedulesDialogEditTitle => 'Edita Oráriu Doutór';

  @override
  String get adminSchedulesDoctorLabel => 'Doutór *';

  @override
  String get adminSchedulesStartTimeLabel => 'Oras hahu (HH:mm) *';

  @override
  String get adminSchedulesEndTimeLabel => 'Oras remata (HH:mm) *';

  @override
  String get adminSchedulesPresentLabel => 'Hadir';

  @override
  String get adminSchedulesPresentYes => 'Hadir';

  @override
  String get adminSchedulesPresentNo => 'La hadir';

  @override
  String get adminSchedulesSave => 'Rai';

  @override
  String get adminSchedulesPresentBadge => 'Hadir';

  @override
  String get adminSchedulesAbsentBadge => 'La hadir / absen';

  @override
  String adminSchedulesShiftValue(String start, String end) {
    return '$start–$end';
  }

  @override
  String get adminSchedulesDelete => 'Hamoos oráriu';

  @override
  String get adminSchedulesDeleteTitle => 'Hamoos oráriu?';

  @override
  String adminSchedulesDeleteMessage(String name) {
    return 'Oráriu $name sei hamoos. Asaun ida ne\'e la bele fila fali.';
  }

  @override
  String get adminSchedulesDeleteConfirm => 'Hamoos';

  @override
  String get adminSchedulesMarkPresent => 'Marka hadir';

  @override
  String get adminSchedulesMarkAbsent => 'Marka la hadir';

  @override
  String adminSchedulesAttendanceSemantics(String name, String status) {
    return '$name: $status';
  }

  @override
  String get adminSchedulesValidationDoctor => 'Doutór obrigatóriu';

  @override
  String get adminSchedulesValidationTime => 'Oras tenke formatu HH:mm';

  @override
  String get adminSchedulesValidationStartEnd =>
      'Oras hahu tenke antes oras remata';

  @override
  String get adminSchedulesNoDoctors => 'Seidauk iha akun doutór.';

  @override
  String get adminSchedulesSaveError => 'Oráriu fui rai ba database lokál.';

  @override
  String get adminSchedulesDeleteError =>
      'Oráriu fui hamoos husi database lokál.';

  @override
  String get adminSchedulesAttendanceError => 'Estadu hadir fui update.';

  @override
  String adminSchedulesSavedSuccess(String name) {
    return 'Oráriu $name rai ona.';
  }

  @override
  String get adminSchedulesDeletedSuccess => 'Oráriu hamoos ona.';

  @override
  String adminSchedulesAttendanceUpdated(String name, String status) {
    return '$name: $status';
  }

  @override
  String adminSchedulesDeleteSemantics(String name) {
    return 'Hamoos oráriu $name';
  }

  @override
  String adminSchedulesEditSemantics(String name) {
    return 'Edita oráriu $name';
  }

  @override
  String get authWelcomeTitle => 'Bemvindu ba IstoriaMed-TL';

  @override
  String get authWelcomeSubtitle =>
      'Tama ka rejista hanesan pasiente atu asesu rejistu mediku Ita-Boot nian.';

  @override
  String get authLoginTitle => 'Tama';

  @override
  String get authLoginSubtitle =>
      'Uza email ka naran uza-na\'in no liafuan-passe.';

  @override
  String get authIdentifierLabel => 'Email ka naran uza-na\'in';

  @override
  String get authIdentifierHint => 'naran@email.com ka uza-na\'in';

  @override
  String get authPasswordLabel => 'Liafuan-passe';

  @override
  String get authPasswordHint => 'Mínimu 8 karakter';

  @override
  String get authLoginButton => 'Tama';

  @override
  String get authLoginLoading => 'Hein tama...';

  @override
  String get authNoAccountPrompt => 'Seidauk iha konta?';

  @override
  String get authRegisterTitle => 'Rejistu Pasiente';

  @override
  String get authRegisterSubtitle =>
      'Rejistu públiku kria de\'it konta pasiente. Obreiru saúde no admin kria husi jestaun unidade.';

  @override
  String get authFullNameLabel => 'Naran kompletu *';

  @override
  String get authBirthDateLabel => 'Data moris';

  @override
  String get authGenderLabel => 'Sexu';

  @override
  String get authBloodTypeLabel => 'Grupu raan';

  @override
  String get authAllergiesLabel => 'Alergia';

  @override
  String get authMunicipalityLabel => 'Munisípiu / enderesu';

  @override
  String get authPostuLabel => 'Postu';

  @override
  String get authSucoLabel => 'Suku';

  @override
  String get authAldeiaLabel => 'Aldeia';

  @override
  String get authPhoneOptionalLabel => 'Telefone (opsional)';

  @override
  String get authEmailLabel => 'Email *';

  @override
  String get authUsernameLabel => 'Naran uza-na\'in *';

  @override
  String get authPasswordMinHint => 'Liafuan-passe (mín. 8 karakter) *';

  @override
  String get authRegisterButton => 'Rejista & Tama';

  @override
  String get authRegisterLoading => 'Rejista hela...';

  @override
  String get authHaveAccountPrompt => 'Iha ona konta?';

  @override
  String get authSwitchToLogin => 'Fila ba Tama';

  @override
  String get authSwitchToRegister => 'Rejista hanesan Pasiente';

  @override
  String get authValidationIdentifier =>
      'Email ka naran uza-na\'in obrigatóriu';

  @override
  String get authValidationPassword => 'Liafuan-passe obrigatóriu';

  @override
  String get authValidationEmail => 'Format email la validu';

  @override
  String get authValidationUsername =>
      'Naran uza-na\'in 3-32 karakter (letra, szám, . _ -)';

  @override
  String get authValidationFullName => 'Naran kompletu obrigatóriu';

  @override
  String get authValidationBirthDateFuture => 'Data moris la bele iha futuru';

  @override
  String get authErrorInvalidCredentials =>
      'Email/uza-na\'in ka liafuan-passe sala.';

  @override
  String get authErrorConflict => 'Email ka naran uza-na\'in rejista ona.';

  @override
  String get authErrorValidation =>
      'Dadus la validu. Verifica fali formuláriu.';

  @override
  String get authErrorNetwork =>
      'La bele konekta ba servidór. Verifica koneksaun internet.';

  @override
  String get authErrorUnauthorized =>
      'Konta la iha asesu ba servisu ida-ne\'e.';

  @override
  String get authErrorUnknown => 'Iha erru bainhira prosesa autentikasaun.';

  @override
  String get authLogoutButton => 'Sai';

  @override
  String get authLogoutConfirmTitle => 'Sai husi aplikasaun?';

  @override
  String get authLogoutConfirmMessage =>
      'Token sesaun sei hasai husi dispositivu no Ita tenke tama fali.';

  @override
  String get authLogoutSuccess => 'Ita sai ona.';

  @override
  String get authSplashMessage => 'Karega sesaun...';

  @override
  String get syncStatusPending => 'Hein sinkronizasaun';

  @override
  String get syncStatusSynced => 'Sinkroniza ba nuvem';

  @override
  String get syncStatusFailed => 'Sala sinkronizasaun';

  @override
  String get syncNow => 'Sinkroniza agora';

  @override
  String get syncNowSyncing => 'Sinkroniza hela...';

  @override
  String get syncLastSync => 'Sinkronizasaun ikus';

  @override
  String get syncOffline =>
      'Offline — alterasaun rai ona no sei haruka bainhira online.';

  @override
  String get syncSuccess => 'Sinkronizasaun kompletu.';

  @override
  String get syncFailed => 'Alguns alterasaun sai falla.';

  @override
  String get adminStatsTitle => 'Estatístika Pasiente';

  @override
  String get adminStatsTotalPatients => 'Totál Pasiente';

  @override
  String get adminStatsError => 'Falla karega estatístika husi servidór.';

  @override
  String get adminStatsOffline => 'Hatudu kontajen pasiente lokál (offline).';

  @override
  String get adminPatientsListTitle => 'Pasiente Rejistadu';

  @override
  String get adminPatientsEmpty => 'Seidauk iha pasiente rejistadu.';

  @override
  String get profileLogout => 'Sai';
}
