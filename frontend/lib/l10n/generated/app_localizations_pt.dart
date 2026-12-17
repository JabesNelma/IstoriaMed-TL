// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get tabHome => 'Início';

  @override
  String get tabIstoria => 'História';

  @override
  String get tabNotifications => 'Notificações';

  @override
  String get tabProfile => 'Perfil';

  @override
  String get loadingData => 'A carregar dados';

  @override
  String get errorTitle => 'Ocorreu um erro';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Fechar';

  @override
  String get save => 'Guardar';

  @override
  String get saving => 'A guardar...';

  @override
  String get finish => 'Concluir';

  @override
  String get notRecorded => 'Não registado';

  @override
  String get notFilled => 'Não preenchido';

  @override
  String get unknown => 'Desconhecido';

  @override
  String get accessDeniedTitle => 'Acesso negado';

  @override
  String get demoIndicatorSemantics => 'Indicador de modo demo';

  @override
  String get languageTitle => 'Idioma';

  @override
  String get languageTet => 'Tetum';

  @override
  String get languagePt => 'Português';

  @override
  String get languageId => 'Bahasa Indonesia';

  @override
  String get rolePatient => 'Paciente';

  @override
  String get roleDoctor => 'Médico';

  @override
  String get roleNurse => 'Enfermeiro';

  @override
  String get roleMidwife => 'Parteira';

  @override
  String get genderMale => 'Masculino';

  @override
  String get genderFemale => 'Feminino';

  @override
  String get genderOther => 'Outro';

  @override
  String get genderUnknown => 'Desconhecido';

  @override
  String get shellPlaceholderMessage =>
      'Fundação da aplicação de registo médico local offline-first.';

  @override
  String get loadingActiveAccount => 'A carregar conta ativa...';

  @override
  String get activeAccountLoadError =>
      'Falha ao carregar a conta ativa da base de dados local.';

  @override
  String get noActiveAccount => 'Ainda não existe conta ativa a mostrar.';

  @override
  String get homeSemantics => 'Página Inicial';

  @override
  String get homeTitle => 'Início';

  @override
  String get homeNotLoadedMessage =>
      'Conta ativa ainda não carregada. Execute a aplicação a partir de main para mostrar o resumo inicial do paciente.';

  @override
  String get homeLoadingSummary => 'A carregar resumo inicial...';

  @override
  String get homeSummaryError =>
      'Falha ao carregar o resumo inicial da base de dados local.';

  @override
  String get emergencyCardTitle => 'Cartão de Identidade de Emergência';

  @override
  String get bloodTypeLabel => 'Grupo Sanguíneo';

  @override
  String get allergyLabel => 'Alergia';

  @override
  String get allergyWarningTitle => 'Alerta de Alergia';

  @override
  String get allergyUnknownCaption =>
      'Ainda não existe registo de alergia para esta conta.';

  @override
  String get allergyNoneCaption => 'Não existe alergia registada.';

  @override
  String get allergyRecordedCaption =>
      'Verifique a alergia antes de administrar medicação.';

  @override
  String allergyPanelSemantics(String heading, String value, String caption) {
    return '$heading: $value. $caption';
  }

  @override
  String get medScheduleTitle => 'Horário de Medicação de Hoje';

  @override
  String get medScheduleAllDone =>
      'Todos os lembretes de medicação de hoje estão concluídos.';

  @override
  String get medScheduleEmpty => 'Não existe horário de medicação para hoje.';

  @override
  String get nextCheckupTitle => 'Próxima Consulta';

  @override
  String get nextCheckupEmpty => 'Ainda não existe próxima consulta agendada.';

  @override
  String get istoriaSemantics => 'Página História';

  @override
  String get istoriaTitle => 'História';

  @override
  String get istoriaNotLoadedMessage =>
      'Conta ativa ainda não carregada. Execute a aplicação a partir de main para mostrar o histórico pessoal.';

  @override
  String get istoriaLoading => 'A carregar histórico de exames...';

  @override
  String get istoriaError =>
      'Falha ao carregar o histórico de exames da base de dados local.';

  @override
  String get istoriaEmptyTitle => 'Ainda não existe histórico de exames';

  @override
  String get istoriaEmptyMessage =>
      'Os exames registados para esta conta aparecerão aqui do mais recente para o mais antigo.';

  @override
  String get istoriaSelfTitle => 'História Pessoal';

  @override
  String istoriaCount(int count) {
    return '$count exames • do mais recente para o mais antigo';
  }

  @override
  String get istoriaActiveOnly => 'Apenas são mostrados exames da conta ativa.';

  @override
  String get istoriaDetailTitle => 'Detalhe do Exame';

  @override
  String get istoriaRecordCardTitle => 'Registo do Exame';

  @override
  String get istoriaRecordDemoNote =>
      'Dados de simulação (DEMO) — apenas leitura.';

  @override
  String get fieldDate => 'Data';

  @override
  String get fieldFacility => 'Unidade de Saúde';

  @override
  String get fieldExaminer => 'Examinador';

  @override
  String get fieldChiefComplaint => 'Queixa Principal';

  @override
  String get fieldSystolic => 'Pressão Arterial Sistólica';

  @override
  String get fieldDiastolic => 'Pressão Arterial Diastólica';

  @override
  String get fieldTemperature => 'Temperatura Corporal';

  @override
  String get fieldWeight => 'Peso Corporal';

  @override
  String get fieldPulse => 'Pulsação';

  @override
  String get fieldDiagnosis => 'Diagnóstico';

  @override
  String get fieldTreatmentPlan => 'Plano de Tratamento';

  @override
  String get fieldNextCheckup => 'Próxima Consulta';

  @override
  String get medicationsTitle => 'Medicação / Receita';

  @override
  String get istoriaReadOnlyNote =>
      'O registo do exame é apenas de leitura. Os metadados do examinador e o conteúdo SOAP não podem ser alterados nem eliminados neste ecrã.';

  @override
  String prescriptionDosage(String dosage) {
    return 'Dose/regra de uso: $dosage';
  }

  @override
  String prescriptionFrequency(String frequency) {
    return 'Frequência: $frequency';
  }

  @override
  String prescriptionDuration(String duration) {
    return 'Duração: $duration';
  }

  @override
  String prescriptionReminderTimes(String times) {
    return 'Horas de lembrete: $times';
  }

  @override
  String frequencyPerDay(int count) {
    return '$count vezes por dia';
  }

  @override
  String durationDays(int count) {
    return '$count dias';
  }

  @override
  String istoriaDiagnosisLine(String diagnosis) {
    return 'Diagnóstico: $diagnosis';
  }

  @override
  String istoriaMedicationLine(String medications) {
    return 'Medicação: $medications';
  }

  @override
  String istoriaExaminerLine(String name, String role) {
    return 'Examinador: $name ($role)';
  }

  @override
  String get openExamDetailSemantics => 'Abrir detalhe do exame';

  @override
  String get notificationsSemantics => 'Página Notificações';

  @override
  String get notificationsHeaderTitle => 'Notificações e Lembretes';

  @override
  String get notificationsNotLoadedMessage =>
      'Conta ativa ainda não carregada. Execute a aplicação a partir de main para mostrar os lembretes na aplicação.';

  @override
  String get notificationsLoading => 'A carregar lembretes...';

  @override
  String get notificationsError =>
      'Falha ao carregar lembretes da base de dados local.';

  @override
  String get notificationsEmptyTitle => 'Ainda não existem lembretes';

  @override
  String get notificationsEmptyMessage =>
      'Os lembretes na aplicação (não são push notifications) para medicação e consultas aparecerão aqui depois de registar uma receita ou consulta.';

  @override
  String notificationsSummary(int pending, int completed) {
    return '$pending pendentes • $completed concluídos';
  }

  @override
  String get notificationsInAppNotice =>
      'Lembretes na aplicação, não são push notifications. Lembretes já passados não são marcados como concluídos automaticamente.';

  @override
  String get notificationTypeMedication => 'Lembrete de Medicação';

  @override
  String get notificationTypeCheckup => 'Lembrete de Consulta';

  @override
  String get notificationStatusCompleted => 'Concluído';

  @override
  String get notificationStatusPending => 'Pendente';

  @override
  String notificationCompletedAt(String value) {
    return 'Concluído em $value';
  }

  @override
  String get markTaken => 'Já Tomado';

  @override
  String get markTakenSuccess => 'Lembrete de medicação marcado como tomado.';

  @override
  String get markTakenError =>
      'Falha ao atualizar o estado do lembrete. Tente novamente.';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileNotLoadedMessage =>
      'Conta ativa ainda não carregada. Execute a aplicação a partir de main para mostrar o perfil demo.';

  @override
  String get profileQrButton => 'QR Code';

  @override
  String get profileFingerprintButton => 'Impressão Digital';

  @override
  String get profileRoleSummaryPatient =>
      'Funcionalidades de paciente: perfil, história pessoal e notificações.';

  @override
  String get profileRoleSummaryDoctor =>
      'Profissional de saúde: funcionalidades de paciente + exames, SOAP e receitas.';

  @override
  String get profileRoleSummaryNurse =>
      'Profissional de saúde: funcionalidades de paciente + exames com S/O.';

  @override
  String get profileRoleSummaryMidwife =>
      'Profissional de saúde: funcionalidades de paciente + exames com S/O.';

  @override
  String get profileRoleSwitcherTitle => 'Trocar Função (SIMULAÇÃO)';

  @override
  String profileRoleSwitcherNotice(String role) {
    return 'Apenas disponível em build debug/demo. Função ativa atual: $role.';
  }

  @override
  String get profileRoleSwitcherButton => 'Trocar Conta Demo';

  @override
  String roleSwitchSuccess(String role) {
    return 'Conta demo ativa: $role';
  }

  @override
  String get roleSwitchError =>
      'Falha ao trocar a conta demo. Tente novamente.';

  @override
  String get profileDemoResetTitle => 'Redefinir Dados Demo (SIMULAÇÃO)';

  @override
  String get profileDemoResetNotice =>
      'Apenas disponível em build debug/demo. Todos os dados locais serão substituídos pelos dados seed fictícios.';

  @override
  String get profileDemoResetButton => 'Redefinir Dados Demo';

  @override
  String get demoResetConfirmTitle => 'Redefinir dados demo?';

  @override
  String get demoResetConfirmMessage =>
      'Dados de pacientes, exames, receitas, notificações e preferências locais serão apagados e substituídos pelo seed demo fictício. Esta ação não pode ser desfeita.';

  @override
  String get demoResetConfirmAction => 'Redefinir';

  @override
  String get demoResetSuccess => 'Dados demo redefinidos para o seed fictício.';

  @override
  String get demoResetError =>
      'Falha ao redefinir os dados demo. Tente novamente.';

  @override
  String get demoResetInProgress => 'A redefinir dados demo...';

  @override
  String get profileHistoryTitle => 'Resumo do Histórico Médico';

  @override
  String get profileHistoryLoading => 'A carregar resumo do histórico...';

  @override
  String get profileHistoryError => 'Falha ao carregar o resumo do histórico.';

  @override
  String get profileHistoryEmpty =>
      'Ainda não existe histórico de exames para esta conta.';

  @override
  String profileHistoryCount(int count) {
    return '$count exames guardados';
  }

  @override
  String profileHistoryLast(String dateTime) {
    return 'Último: $dateTime';
  }

  @override
  String get profileViewIstoria => 'Ver História';

  @override
  String get profileCoverSemantics => 'Imagem de capa do perfil local';

  @override
  String get profileAvatarSemantics => 'Foto de perfil local';

  @override
  String roleBadgeSemantics(String role) {
    return 'Distintivo de função $role';
  }

  @override
  String get qrDialogTitle => 'QR de Identidade';

  @override
  String get qrDialogNote =>
      'Contém apenas um identificador demo aleatório não sensível. Não inclui nome, data de nascimento, alergias, diagnóstico ou outros dados de saúde.';

  @override
  String get qrSemantics => 'QR com identificador demo não sensível';

  @override
  String get fingerprintDialogTitle => 'Verificação de Impressão Digital';

  @override
  String get fingerprintSimulationNote =>
      'Use o sensor de impressão digital do dispositivo. Nenhuma imagem/template biométrico é guardado; apenas um token dummy mapeado para pacientes demo. Fallback de simulação disponível com rótulo SIMULAÇÃO.';

  @override
  String get runningSimulation => 'A executar simulação...';

  @override
  String get runSimulation => 'Executar Simulação';

  @override
  String get simulationFailed =>
      'Não foi possível executar a simulação. Tente novamente.';

  @override
  String get repeatSimulation => 'Repetir Simulação';

  @override
  String get noDemoPatientMatch =>
      'Nenhum paciente demo corresponde a esta simulação.';

  @override
  String get matchedDemoPatient => 'Corresponde ao paciente demo:';

  @override
  String get simulationStatusDummy =>
      'Estado: SIMULAÇÃO (dummy, não é identidade oficial)';

  @override
  String get roleSwitcherDialogTitle => 'Trocar Função';

  @override
  String get roleSwitcherDialogNote =>
      'SIMULAÇÃO — escolher uma função substitui a conta ativa pela conta dummy dessa função. A função da conta não é alterada.';

  @override
  String get roleSelectionTitle => 'Escolher Função Demo';

  @override
  String get roleSelectionSubtitle =>
      'Use a aplicação com a conta dummy da função selecionada.';

  @override
  String get roleSelectionDemoLabel => 'DEMO / SIMULAÇÃO';

  @override
  String get roleSelectionDemoNote =>
      'SIMULAÇÃO — Todos os dados e contas são fictícios. Escolher uma função substitui a conta ativa pela conta dummy dessa função; a função da conta não é alterada.';

  @override
  String get roleSelectionContinue => 'Continuar';

  @override
  String get roleSelectionContinuing => 'A ativar conta...';

  @override
  String get roleSelectionError =>
      'Falha ao trocar a conta demo. Tente novamente.';

  @override
  String roleSelectionOptionSemantics(String role, String summary) {
    return '$role: $summary';
  }

  @override
  String roleSelectionSelectedSemantics(String role) {
    return 'Função $role selecionada';
  }

  @override
  String get biodataTitle => 'Dados Pessoais';

  @override
  String get biodataFullName => 'Nome completo';

  @override
  String get biodataBirthDate => 'Data de nascimento';

  @override
  String get biodataGender => 'Género';

  @override
  String get biodataMunicipality => 'Município';

  @override
  String get biodataPostu => 'Postu';

  @override
  String get biodataSuco => 'Suco';

  @override
  String get biodataAldeia => 'Aldeia';

  @override
  String get biodataPhone => 'Número de telefone';

  @override
  String get patientSearchTitle => 'Exame do Paciente';

  @override
  String get examinationTitle => 'Exame do Paciente';

  @override
  String get examinationDeniedMessage =>
      'O exame do paciente só está disponível para médico, enfermeiro e parteira.';

  @override
  String get patientSearchDeniedMessage =>
      'Fluxo de exame do paciente só está disponível para médico, enfermeiro e parteira.';

  @override
  String get simulatedBiometricTitle => 'Identificação por impressão digital';

  @override
  String get simulatedBiometricNote =>
      'Use o sensor de impressão digital do dispositivo. Se indisponível, o fallback SIMULAÇÃO escolhe um paciente demo pré-mapeado. Nenhuma imagem/template biométrico é guardado.';

  @override
  String get biometricDialogTitle => 'Verificação de Impressão Digital';

  @override
  String get biometricRunButton => 'Executar Simulação (SIMULAÇÃO)';

  @override
  String get biometricSelectedTitle => 'Paciente demo selecionado:';

  @override
  String get biometricNoMapped =>
      'Nenhum paciente demo mapeado para este token.';

  @override
  String get openExamination => 'Abrir Exame';

  @override
  String get patientSearchIntro =>
      'Pesquisar pacientes por parte do nome, ano de nascimento ou data de nascimento. Os dados vêm apenas da base de dados local do dispositivo.';

  @override
  String get patientSearchNameLabel => 'Nome do paciente';

  @override
  String get patientSearchNameHint => 'Digite parte do nome';

  @override
  String get patientSearchBirthYearLabel => 'Ano de nascimento';

  @override
  String get patientSearchBirthYearHint => 'ex: 1998';

  @override
  String get patientSearchBirthDateLabel => 'Data de nascimento';

  @override
  String get pickBirthDate => 'Escolher data de nascimento';

  @override
  String get patientSearchSubmit => 'Pesquisar Paciente';

  @override
  String get patientSearchReset => 'Reiniciar';

  @override
  String get patientSearchRegister => 'Registar Novo Paciente';

  @override
  String get patientSearchError =>
      'Falha ao pesquisar pacientes na base de dados local.';

  @override
  String get patientSearchEmpty =>
      'Nenhum paciente corresponde à pesquisa ou aos filtros.';

  @override
  String patientSearchCount(int count) {
    return '$count pacientes encontrados';
  }

  @override
  String get patientSearchAmbiguous =>
      'Vários pacientes correspondem. Escolha um resultado explicitamente para que o paciente examinado não seja ambíguo.';

  @override
  String patientResultBirth(String date) {
    return 'Nascimento: $date';
  }

  @override
  String patientResultGender(String gender) {
    return 'Género: $gender';
  }

  @override
  String patientResultId(String id) {
    return 'ID: $id';
  }

  @override
  String newPatientRegistered(String name) {
    return 'Novo paciente registado com sucesso: $name';
  }

  @override
  String get registrationTitle => 'Registar Novo Paciente';

  @override
  String get registrationDeniedMessage =>
      'O registo de novo paciente só está disponível para médico, enfermeiro, parteira e administrador do hospital.';

  @override
  String get registrationIntro =>
      'Registe um novo paciente. O nome completo e a data de nascimento são obrigatórios. O número de telefone é opcional para que pacientes sem telefone possam ser registados.';

  @override
  String get registrationNameLabel => 'Nome completo *';

  @override
  String get registrationNameHint => 'Nome do paciente';

  @override
  String get registrationGenderLabel => 'Género (opcional)';

  @override
  String get registrationBloodTypeLabel => 'Grupo sanguíneo (opcional)';

  @override
  String get registrationPhoneLabel => 'Número de telefone (opcional)';

  @override
  String get registrationPhoneHint => 'Pode deixar vazio';

  @override
  String get registrationAllergiesLabel => 'Alergias (opcional)';

  @override
  String get registrationMunicipalityLabel => 'Município (opcional)';

  @override
  String get registrationPostuLabel => 'Postu (opcional)';

  @override
  String get registrationSucoLabel => 'Suco (opcional)';

  @override
  String get registrationAldeiaLabel => 'Aldeia (opcional)';

  @override
  String get registrationSave => 'Guardar Paciente';

  @override
  String get registrationSaving => 'A guardar...';

  @override
  String get registrationSavedTitle => 'Paciente registado com sucesso';

  @override
  String get registrationDuplicateTitle => 'Possível duplicação de paciente';

  @override
  String get registrationDuplicateMessage =>
      'Já existe um paciente com o mesmo nome e data de nascimento. Verifique novamente para evitar duplicação. Os dados não são fundidos automaticamente.';

  @override
  String get registrationDuplicateContinue => 'Guardar Mesmo Assim';

  @override
  String get registrationDone => 'Concluir';

  @override
  String get registrationSubmitError =>
      'Falha ao guardar o paciente na base de dados local. Verifique os dados e tente novamente.';

  @override
  String registrationRoleLine(String role) {
    return 'Função: $role';
  }

  @override
  String registrationPhoneLine(String phone) {
    return 'Telefone: $phone';
  }

  @override
  String get registrationSavedLocal =>
      'Dados guardados na base de dados local do dispositivo.';

  @override
  String get examinationPatientCardTitle => 'Paciente em exame';

  @override
  String get examinationSessionTitle => 'Sessão de exame';

  @override
  String examinationActiveAccount(String name, String id) {
    return 'Conta ativa: $name ($id)';
  }

  @override
  String get examinationSessionNote =>
      'O paciente em exame é selecionado separadamente e não altera a conta ativa. Os separadores pessoais continuam a mostrar os dados da conta ativa.';

  @override
  String get preExamSectionTitle => 'Resumo pré-exame';

  @override
  String get preExamAllergyWarningTitle => 'Alerta de alergia';

  @override
  String get preExamAllergyUnknownTitle => 'Alergia ainda desconhecida';

  @override
  String get preExamAllergyUnknownMessage =>
      'Os dados de alergia do paciente ainda não foram preenchidos. Este estado é diferente de \'sem alergia\'.';

  @override
  String get preExamAllergyNoneTitle => 'Sem alergia conhecida';

  @override
  String get preExamPriorExaminersTitle => 'Examinadores anteriores';

  @override
  String get preExamPriorExaminersEmpty =>
      'Ainda não existem examinadores anteriores para este paciente.';

  @override
  String get preExamHistoryTitle => 'Histórico de exames anteriores';

  @override
  String get preExamHistoryEmpty =>
      'Ainda não existe histórico de exames anteriores para este paciente.';

  @override
  String get preExamSummaryLoadError =>
      'Falha ao carregar o resumo do histórico da base de dados local.';

  @override
  String preExamLastExaminer(String date) {
    return 'Último: $date';
  }

  @override
  String preExamHistoryComplaint(String value) {
    return 'Queixa: $value';
  }

  @override
  String preExamHistoryExaminer(String name, String role) {
    return 'Examinador: $name ($role)';
  }

  @override
  String preExamAllergySemantics(String text) {
    return 'Alerta de alergia: $text';
  }

  @override
  String get soapSectionTitle => 'Formulário SOAP';

  @override
  String get soapStageTitle =>
      'Etapa 2: Subjective, Objective, Assessment & Plan';

  @override
  String get soapStageNote =>
      'Preencha a queixa principal e os sinais vitais. Diagnóstico, receita e data de consulta só podem ser preenchidos pelo médico. Verifique novamente antes de guardar o exame.';

  @override
  String get soapSectionSubjective => 'S — Subjective';

  @override
  String get soapSectionObjective => 'O — Objective';

  @override
  String get soapSectionAssessment => 'A — Assessment';

  @override
  String get soapSectionPlan => 'P — Plan';

  @override
  String get soapAssessmentQuickTitle => 'Diagnóstico rápido';

  @override
  String get soapAssessmentQuickHint => 'Escolha um se adequado (opcional).';

  @override
  String get soapFreeDiagnosisLabel => 'Diagnóstico livre (opcional)';

  @override
  String get soapFreeDiagnosisHint => 'ex: Gastroenterite aguda';

  @override
  String get soapPlanNoteLabel => 'Nota do plano (opcional)';

  @override
  String get soapPlanNoteHint => 'ex: Repouso, consulta em 3 dias';

  @override
  String get soapPrescriptionsTitle => 'Receita';

  @override
  String get soapPrescriptionsEmptyNote =>
      'Ainda não existe receita. Preencha um item de receita ou deixe vazio.';

  @override
  String get soapPrescriptionItemTitle => 'Receita';

  @override
  String get soapMedicineNameLabel => 'Nome do medicamento *';

  @override
  String get soapDosageLabel => 'Dose/regra de uso *';

  @override
  String get soapFrequencyLabel => 'Frequência por dia *';

  @override
  String get soapDurationLabel => 'Duração (dias) *';

  @override
  String get soapReminderTimesLabel =>
      'Horas de lembrete (HH:mm, separar por vírgula, opcional)';

  @override
  String get soapReminderTimesHint => 'ex: 08:00, 20:00';

  @override
  String get soapAddPrescription => 'Adicionar receita';

  @override
  String get soapRemovePrescription => 'Remover receita';

  @override
  String get soapNextCheckupLabel => 'Data de consulta (opcional)';

  @override
  String get soapNextCheckupHint => 'YYYY-MM-DD';

  @override
  String get soapPickNextCheckup => 'Escolher data de consulta';

  @override
  String get soapAppointmentSection => 'Data de consulta';

  @override
  String get soapRoleRestrictedTitle => 'Acesso A/P limitado';

  @override
  String get soapRoleRestrictedMessage =>
      'As secções Assessment (A), Plan (P), receita e data de consulta só podem ser preenchidas pelo médico. Enfermeiro e parteira preenchem apenas S/O.';

  @override
  String get soapSummaryDiagnosis => 'Diagnóstico';

  @override
  String get soapSummaryPlanNote => 'Nota do plano';

  @override
  String get soapSummaryPrescriptions => 'Receita';

  @override
  String get soapSummaryPrescriptionEmpty => 'Não preenchido';

  @override
  String get soapSummaryNextCheckup => 'Data de consulta';

  @override
  String get soapComplaintLabel => 'Queixa principal *';

  @override
  String get soapComplaintHint => 'ex: Queixa principal do paciente';

  @override
  String get soapComplaintDetailLabel => 'Descrição adicional (opcional)';

  @override
  String get soapSystolicLabel => 'Pressão arterial sistólica (mmHg)';

  @override
  String get soapDiastolicLabel => 'Pressão arterial diastólica (mmHg)';

  @override
  String get soapTemperatureLabel => 'Temperatura corporal (°C)';

  @override
  String get soapWeightLabel => 'Peso corporal (kg)';

  @override
  String get soapPulseLabel => 'Pulsação (bpm)';

  @override
  String get soapOptionalHint => 'Opcional — pode deixar vazio';

  @override
  String get soapVitalsNote =>
      'Todos os sinais vitais são opcionais. Preencha apenas os medidos.';

  @override
  String get soapSubmitButton => 'Validar Formulário SOAP';

  @override
  String get soapValidatedTitle => 'Entrada SOAP válida';

  @override
  String get soapValidatedStageNote =>
      'Os valores foram validados e estão prontos para guardar no registo médico.';

  @override
  String get soapSaveButton => 'Guardar Exame';

  @override
  String get soapSavingButton => 'A guardar...';

  @override
  String get soapSaveSuccess => 'Exame guardado com sucesso no registo médico.';

  @override
  String get soapSaveImmutableNote =>
      'O registo do exame e os metadados do examinador não podem ser editados nem eliminados.';

  @override
  String get soapSaveError =>
      'Falha ao guardar o exame. Nenhum dado foi guardado; tente novamente.';

  @override
  String get soapExtremeDialogTitle => 'Confirmação de valores extremos';

  @override
  String get soapExtremeDialogMessage =>
      'Alguns valores estão fora do intervalo razoável de introdução. Verifique novamente antes de continuar. Os valores não serão corrigidos automaticamente.';

  @override
  String get soapExtremeCancel => 'Rever';

  @override
  String get soapExtremeConfirm => 'Continuar Mesmo Assim';

  @override
  String get soapFieldSystolic => 'Pressão arterial sistólica';

  @override
  String get soapFieldDiastolic => 'Pressão arterial diastólica';

  @override
  String get soapFieldTemperature => 'Temperatura corporal';

  @override
  String get soapFieldWeight => 'Peso corporal';

  @override
  String get soapFieldPulse => 'Pulsação';

  @override
  String soapExtremeWarning(
    String field,
    String value,
    String unit,
    String min,
    String max,
  ) {
    return '$field ($value $unit) está fora do intervalo razoável $min–$max $unit.';
  }

  @override
  String get soapSummaryComplaint => 'Queixa principal';

  @override
  String get soapSummaryDetail => 'Descrição adicional';

  @override
  String get soapSummaryBloodPressure => 'Pressão arterial';

  @override
  String get soapSummaryTemperature => 'Temperatura corporal';

  @override
  String get soapSummaryWeight => 'Peso corporal';

  @override
  String get soapSummaryPulse => 'Pulsação';

  @override
  String soapPrescriptionSummary(
    String medicine,
    String dosage,
    int frequency,
    int duration,
  ) {
    return '$medicine ($dosage, ${frequency}x/dia, $duration dias)';
  }

  @override
  String get validationNameRequired => 'O nome completo é obrigatório';

  @override
  String get validationBirthGroup => 'A data de nascimento é obrigatória';

  @override
  String get validationBirthInvalid => 'Data de nascimento inválida';

  @override
  String get validationBirthFuture =>
      'A data de nascimento não pode estar no futuro';

  @override
  String get validationDateFormat => 'O formato da data deve ser YYYY-MM-DD';

  @override
  String get validationYearFormat =>
      'O ano de nascimento deve ter 4 dígitos (1900–2200)';

  @override
  String get validationYearRange =>
      'O ano de nascimento deve estar entre 1900 e 2200';

  @override
  String get validationDateControlInvalid => 'Data de consulta inválida';

  @override
  String get validationDateControlPast =>
      'A data de consulta não pode ser anterior à data do exame';

  @override
  String get validationDateFormatCheckup =>
      'O formato da data deve ser YYYY-MM-DD (ex: 2026-12-31)';

  @override
  String get validationQuickDiagnosisUnknown =>
      'Opção de diagnóstico rápido desconhecida';

  @override
  String get validationMedicineRequired =>
      'O nome do medicamento é obrigatório';

  @override
  String get validationDosageRequired => 'A dose/regra de uso é obrigatória';

  @override
  String get validationFrequencyRequired =>
      'A frequência por dia é obrigatória';

  @override
  String get validationDurationRequired => 'A duração em dias é obrigatória';

  @override
  String get validationReminderFormat =>
      'As horas de lembrete devem estar no formato HH:mm (ex: 08:00, 20:00)';

  @override
  String get validationNumberInvalid => 'Introduza um número válido';

  @override
  String get validationNumberNegative => 'O valor não pode ser negativo';

  @override
  String get validationNumberPositive => 'O valor deve ser superior a 0';

  @override
  String get validationNumberWhole => 'Deve ser um número inteiro';

  @override
  String get validationComplaintRequired => 'A queixa principal é obrigatória';

  @override
  String get unitBloodPressure => 'mmHg';

  @override
  String get unitTemperature => '°C';

  @override
  String get unitWeight => 'kg';

  @override
  String get unitPulse => 'bpm';

  @override
  String get unsavedChangesTitle => 'Alterações não guardadas';

  @override
  String get unsavedChangesMessage =>
      'Existem alterações não guardadas. Sair sem guardar?';

  @override
  String get unsavedChangesStay => 'Ficar aqui';

  @override
  String get unsavedChangesDiscard => 'Sair sem guardar';

  @override
  String patientResultOpenSemantics(String name) {
    return 'Abrir exame de $name';
  }

  @override
  String notificationCompleteSemantics(String title) {
    return 'Marcar $title como já tomado';
  }

  @override
  String get loadingPatientSearch => 'A pesquisar pacientes...';

  @override
  String get loadingPreExamSummary => 'A carregar resumo pré-exame...';

  @override
  String get settingsTitle => 'Definições';

  @override
  String get settingsSubtitle =>
      'Configure as preferências locais da aplicação. A alteração de idioma aplica-se imediatamente.';

  @override
  String get biometricPromptReason =>
      'Autentique para identificar o paciente demo';

  @override
  String get biometricRealNote =>
      'Use o sensor de impressão digital do dispositivo. Nenhuma imagem/template biométrico é guardado; apenas um token dummy mapeado para pacientes demo. Fallback de simulação disponível com rótulo SIMULAÇÃO.';

  @override
  String get biometricVerifyButton => 'Verificar Impressão Digital';

  @override
  String get biometricVerifying => 'A verificar impressão digital...';

  @override
  String get biometricAuthFailed =>
      'A verificação da impressão digital falhou. Tente novamente ou use a simulação.';

  @override
  String get biometricAuthCancelled =>
      'A verificação da impressão digital foi cancelada.';

  @override
  String get biometricAuthUnavailable =>
      'Este dispositivo não suporta biometria ou o plugin não está disponível.';

  @override
  String get biometricAuthNotEnrolled =>
      'Ainda não existe impressão digital registada no dispositivo.';

  @override
  String get biometricAuthLockedOut =>
      'A biometria está bloqueada temporariamente devido a demasiadas tentativas. Tente novamente mais tarde.';

  @override
  String get biometricAuthError =>
      'Ocorreu um erro na verificação biométrica. Tente novamente ou use a simulação.';

  @override
  String get biometricFallbackHint =>
      'Se o dispositivo/emulador não suportar impressão digital, use a simulação com rótulo SIMULAÇÃO.';

  @override
  String get roleAdmin => 'Administrador do Hospital';

  @override
  String get profileRoleSummaryAdmin =>
      'Operações hospitalares: registo de pacientes, stock de medicamentos, horários médicos e consultas de hoje.';

  @override
  String get roleSelectionNoAccount =>
      'Ainda não existe conta para esta função. Registe um paciente através da função Administrador.';

  @override
  String get adminTabOverview => 'Operações';

  @override
  String get adminTabConsultations => 'Consultas de Hoje';

  @override
  String get adminTabStock => 'Stock de Medicamentos';

  @override
  String get adminTabSchedules => 'Horário de Médicos';

  @override
  String get adminOverviewTitle => 'Operações Admin';

  @override
  String get adminOverviewSubtitle =>
      'Gerir o registo de pacientes e as operações do hospital. O admin não escreve registos médicos nem SOAP.';

  @override
  String get adminOverviewRegisterTitle => 'Registar Novo Paciente';

  @override
  String get adminOverviewRegisterDescription =>
      'Adicione um novo paciente à base de dados local, incluindo pacientes sem telefone.';

  @override
  String get adminOverviewRegisterButton => 'Registar Paciente';

  @override
  String get adminOverviewPatientsNote =>
      'Numa instalação nova, os dados de pacientes começam vazios. Registe pacientes através do botão acima.';

  @override
  String get adminOverviewConsultationsNote =>
      'Consultas de hoje: ver apenas os registos médicos criados hoje.';

  @override
  String get adminOverviewStockNote =>
      'Stock de medicamentos: adicionar, editar ou reduzir stock e ver o indicador de stock baixo.';

  @override
  String get adminOverviewSchedulesNote =>
      'Horário de médicos: definir horários e marcar presença ou ausência.';

  @override
  String get adminConsultationsTitle => 'Consultas de Hoje';

  @override
  String get adminConsultationsSubtitle =>
      'Lista de consultas registadas hoje (data local). Apenas leitura — o admin não pode alterar nem apagar registos médicos.';

  @override
  String get adminConsultationsLoading => 'A carregar consultas de hoje...';

  @override
  String get adminConsultationsError =>
      'Falha ao carregar as consultas de hoje da base de dados local.';

  @override
  String get adminConsultationsEmptyTitle => 'Ainda não há consultas hoje';

  @override
  String get adminConsultationsEmptyMessage =>
      'Os registos médicos criados hoje aparecerão aqui.';

  @override
  String adminConsultationsCount(int count) {
    return '$count consultas hoje';
  }

  @override
  String get adminConsultationPatientLabel => 'Paciente';

  @override
  String get adminConsultationExaminerLabel => 'Médico/Examinador';

  @override
  String get adminConsultationTimeLabel => 'Hora';

  @override
  String get adminConsultationComplaintLabel => 'Queixa';

  @override
  String get adminConsultationDiagnosisLabel => 'Diagnóstico';

  @override
  String get adminConsultationFacilityLabel => 'Unidade';

  @override
  String adminConsultationsDateLabel(String date) {
    return 'Data de hoje: $date';
  }

  @override
  String get adminStockTitle => 'Stock de Medicamentos';

  @override
  String get adminStockSubtitle =>
      'Gerir o stock de medicamentos do hospital e ver o indicador de stock baixo.';

  @override
  String get adminStockLoading => 'A carregar stock de medicamentos...';

  @override
  String get adminStockError =>
      'Falha ao carregar o stock de medicamentos da base de dados local.';

  @override
  String get adminStockEmptyTitle => 'Ainda não há stock de medicamentos';

  @override
  String get adminStockEmptyMessage =>
      'Adicione um medicamento novo para começar a gerir o stock.';

  @override
  String get adminStockAddButton => 'Adicionar Medicamento';

  @override
  String get adminStockAddSemantics => 'Adicionar novo medicamento';

  @override
  String get adminStockDialogAddTitle => 'Adicionar Medicamento';

  @override
  String get adminStockDialogEditTitle => 'Editar Medicamento';

  @override
  String get adminStockNameLabel => 'Nome do medicamento *';

  @override
  String get adminStockNameHint => 'Ex: Paracetamol';

  @override
  String get adminStockQuantityLabel => 'Quantidade em stock *';

  @override
  String get adminStockUnitLabel => 'Unidade *';

  @override
  String get adminStockUnitHint => 'Ex: comprimido, frasco';

  @override
  String get adminStockMinimumLabel => 'Limite mínimo *';

  @override
  String get adminStockSave => 'Guardar';

  @override
  String get adminStockLowBadge => 'Stock baixo';

  @override
  String get adminStockNormalBadge => 'Stock seguro';

  @override
  String adminStockQuantityValue(int quantity, String unit) {
    return '$quantity $unit';
  }

  @override
  String adminStockMinimumValue(int minimum, String unit) {
    return 'Mín. $minimum $unit';
  }

  @override
  String get adminStockIncrease => 'Aumentar stock';

  @override
  String get adminStockDecrease => 'Reduzir stock';

  @override
  String get adminStockEdit => 'Editar medicamento';

  @override
  String get adminStockDelete => 'Apagar medicamento';

  @override
  String adminStockIncreaseSemantics(String name) {
    return 'Aumentar stock de $name';
  }

  @override
  String adminStockDecreaseSemantics(String name) {
    return 'Reduzir stock de $name';
  }

  @override
  String adminStockEditSemantics(String name) {
    return 'Editar medicamento $name';
  }

  @override
  String adminStockDeleteSemantics(String name) {
    return 'Apagar medicamento $name';
  }

  @override
  String get adminStockDeleteTitle => 'Apagar medicamento?';

  @override
  String adminStockDeleteMessage(String name) {
    return 'O medicamento $name será removido do stock. Esta ação não pode ser revertida.';
  }

  @override
  String get adminStockDeleteConfirm => 'Apagar';

  @override
  String get adminStockValidationName => 'Nome do medicamento é obrigatório';

  @override
  String get adminStockValidationQuantity =>
      'A quantidade deve ser um número inteiro igual ou maior que 0';

  @override
  String get adminStockValidationUnit => 'Unidade é obrigatória';

  @override
  String get adminStockValidationMinimum =>
      'O limite mínimo deve ser um número inteiro igual ou maior que 0';

  @override
  String get adminStockSaveError =>
      'Falha ao guardar o stock na base de dados local.';

  @override
  String get adminStockDeleteError =>
      'Falha ao apagar o stock da base de dados local.';

  @override
  String get adminStockAdjustError => 'Falha ao alterar a quantidade em stock.';

  @override
  String adminStockCreatedSuccess(String name) {
    return 'Medicamento $name guardado.';
  }

  @override
  String adminStockUpdatedSuccess(String name) {
    return 'Medicamento $name atualizado.';
  }

  @override
  String adminStockDeletedSuccess(String name) {
    return 'Medicamento $name apagado.';
  }

  @override
  String get adminStockInsufficientMessage =>
      'Stock insuficiente para reduzir.';

  @override
  String get adminSchedulesTitle => 'Horário de Médicos';

  @override
  String get adminSchedulesSubtitle =>
      'Gerir horários e presença dos médicos. Filtre data e hora para ver quais médicos estão de serviço ou ausentes.';

  @override
  String get adminSchedulesFilterTitle => 'Filtrar data e hora';

  @override
  String get adminSchedulesDateLabel => 'Data';

  @override
  String get adminSchedulesTimeLabel => 'Hora';

  @override
  String get adminSchedulesPickDate => 'Escolher data do horário';

  @override
  String get adminSchedulesPickTime => 'Escolher hora do filtro';

  @override
  String get adminSchedulesLoading => 'A carregar horários dos médicos...';

  @override
  String get adminSchedulesError =>
      'Falha ao carregar os horários dos médicos da base de dados local.';

  @override
  String get adminSchedulesEmptyTitle => 'Sem horários de médicos';

  @override
  String get adminSchedulesEmptyMessage =>
      'Ainda não há horários de médicos para esta data e hora.';

  @override
  String adminSchedulesCount(int count) {
    return '$count horários';
  }

  @override
  String adminSchedulesListHeading(String date, String time) {
    return 'Horários ativos em $date às $time';
  }

  @override
  String get adminSchedulesAddButton => 'Adicionar Horário';

  @override
  String get adminSchedulesDialogAddTitle => 'Adicionar Horário de Médico';

  @override
  String get adminSchedulesDialogEditTitle => 'Editar Horário de Médico';

  @override
  String get adminSchedulesDoctorLabel => 'Médico *';

  @override
  String get adminSchedulesStartTimeLabel => 'Hora de início (HH:mm) *';

  @override
  String get adminSchedulesEndTimeLabel => 'Hora de fim (HH:mm) *';

  @override
  String get adminSchedulesPresentLabel => 'Presente';

  @override
  String get adminSchedulesPresentYes => 'Presente';

  @override
  String get adminSchedulesPresentNo => 'Ausente';

  @override
  String get adminSchedulesSave => 'Guardar';

  @override
  String get adminSchedulesPresentBadge => 'Presente';

  @override
  String get adminSchedulesAbsentBadge => 'Não presente / ausente';

  @override
  String adminSchedulesShiftValue(String start, String end) {
    return '$start–$end';
  }

  @override
  String get adminSchedulesDelete => 'Apagar horário';

  @override
  String get adminSchedulesDeleteTitle => 'Apagar horário?';

  @override
  String adminSchedulesDeleteMessage(String name) {
    return 'O horário de $name será apagado. Esta ação não pode ser revertida.';
  }

  @override
  String get adminSchedulesDeleteConfirm => 'Apagar';

  @override
  String get adminSchedulesMarkPresent => 'Marcar presente';

  @override
  String get adminSchedulesMarkAbsent => 'Marcar ausente';

  @override
  String adminSchedulesAttendanceSemantics(String name, String status) {
    return '$name: $status';
  }

  @override
  String get adminSchedulesValidationDoctor => 'Médico é obrigatório';

  @override
  String get adminSchedulesValidationTime => 'Hora deve estar no formato HH:mm';

  @override
  String get adminSchedulesValidationStartEnd =>
      'A hora de início deve ser anterior à hora de fim';

  @override
  String get adminSchedulesNoDoctors => 'Ainda não há contas de médico.';

  @override
  String get adminSchedulesSaveError =>
      'Falha ao guardar o horário na base de dados local.';

  @override
  String get adminSchedulesDeleteError =>
      'Falha ao apagar o horário da base de dados local.';

  @override
  String get adminSchedulesAttendanceError => 'Falha ao atualizar a presença.';

  @override
  String adminSchedulesSavedSuccess(String name) {
    return 'Horário de $name guardado.';
  }

  @override
  String get adminSchedulesDeletedSuccess => 'Horário apagado.';

  @override
  String adminSchedulesAttendanceUpdated(String name, String status) {
    return '$name: $status';
  }

  @override
  String adminSchedulesDeleteSemantics(String name) {
    return 'Apagar horário de $name';
  }

  @override
  String adminSchedulesEditSemantics(String name) {
    return 'Editar horário de $name';
  }

  @override
  String get authWelcomeTitle => 'Bem-vindo ao IstoriaMed-TL';

  @override
  String get authWelcomeSubtitle =>
      'Entre ou registe-se como paciente para aceder ao seu registo médico.';

  @override
  String get authLoginTitle => 'Entrar';

  @override
  String get authLoginSubtitle =>
      'Use o email ou nome de utilizador e a palavra-passe da sua conta.';

  @override
  String get authIdentifierLabel => 'Email ou nome de utilizador';

  @override
  String get authIdentifierHint => 'nome@email.com ou utilizador';

  @override
  String get authPasswordLabel => 'Palavra-passe';

  @override
  String get authPasswordHint => 'Mínimo 8 caracteres';

  @override
  String get authLoginButton => 'Entrar';

  @override
  String get authLoginLoading => 'A entrar...';

  @override
  String get authNoAccountPrompt => 'Ainda não tem conta?';

  @override
  String get authRegisterTitle => 'Registo de Paciente';

  @override
  String get authRegisterSubtitle =>
      'O registo público cria apenas contas de paciente. Pessoal de saúde e administradores são criados pela gestão da unidade.';

  @override
  String get authFullNameLabel => 'Nome completo *';

  @override
  String get authBirthDateLabel => 'Data de nascimento';

  @override
  String get authGenderLabel => 'Sexo';

  @override
  String get authBloodTypeLabel => 'Grupo sanguíneo';

  @override
  String get authAllergiesLabel => 'Alergias';

  @override
  String get authMunicipalityLabel => 'Município / endereço';

  @override
  String get authPostuLabel => 'Posto';

  @override
  String get authSucoLabel => 'Suco';

  @override
  String get authAldeiaLabel => 'Aldeia';

  @override
  String get authPhoneOptionalLabel => 'Telefone (opcional)';

  @override
  String get authEmailLabel => 'Email *';

  @override
  String get authUsernameLabel => 'Nome de utilizador *';

  @override
  String get authPasswordMinHint => 'Palavra-passe (mín. 8 caracteres) *';

  @override
  String get authRegisterButton => 'Registar e Entrar';

  @override
  String get authRegisterLoading => 'A registar...';

  @override
  String get authHaveAccountPrompt => 'Já tem conta?';

  @override
  String get authSwitchToLogin => 'Voltar a Entrar';

  @override
  String get authSwitchToRegister => 'Registar como Paciente';

  @override
  String get authValidationIdentifier =>
      'Email ou nome de utilizador obrigatório';

  @override
  String get authValidationPassword => 'Palavra-passe obrigatória';

  @override
  String get authValidationEmail => 'Formato de email inválido';

  @override
  String get authValidationUsername =>
      'Nome de utilizador com 3-32 caracteres (letras, números, . _ -)';

  @override
  String get authValidationFullName => 'Nome completo obrigatório';

  @override
  String get authValidationBirthDateFuture =>
      'Data de nascimento não pode estar no futuro';

  @override
  String get authErrorInvalidCredentials =>
      'Email/utilizador ou palavra-passe incorretos.';

  @override
  String get authErrorConflict => 'Email ou nome de utilizador já registado.';

  @override
  String get authErrorValidation => 'Dados inválidos. Verifique o formulário.';

  @override
  String get authErrorNetwork =>
      'Não foi possível ligar ao servidor. Verifique a ligação à internet.';

  @override
  String get authErrorUnauthorized => 'A conta não tem acesso a este serviço.';

  @override
  String get authErrorUnknown => 'Ocorreu um erro ao processar a autenticação.';

  @override
  String get authLogoutButton => 'Sair';

  @override
  String get authLogoutConfirmTitle => 'Sair da aplicação?';

  @override
  String get authLogoutConfirmMessage =>
      'O token de sessão será removido do dispositivo e terá de entrar novamente.';

  @override
  String get authLogoutSuccess => 'Sessão terminada.';

  @override
  String get authSplashMessage => 'A carregar sessão...';

  @override
  String get syncStatusPending => 'A aguardar sincronização';

  @override
  String get syncStatusSynced => 'Sincronizado com a nuvem';

  @override
  String get syncStatusFailed => 'Falha na sincronização';

  @override
  String get syncNow => 'Sincronizar agora';

  @override
  String get syncNowSyncing => 'A sincronizar...';

  @override
  String get syncLastSync => 'Última sincronização';

  @override
  String get syncOffline =>
      'Offline — alterações guardadas serão enviadas quando houver ligação.';

  @override
  String get syncSuccess => 'Sincronização concluída.';

  @override
  String get syncFailed => 'Algumas alterações falharam ao sincronizar.';

  @override
  String get adminStatsTitle => 'Estatísticas de Pacientes';

  @override
  String get adminStatsTotalPatients => 'Total de Pacientes';

  @override
  String get adminStatsError => 'Falha ao carregar estatísticas do servidor.';

  @override
  String get adminStatsOffline =>
      'A mostrar contagem local de pacientes (offline).';

  @override
  String get adminPatientsListTitle => 'Pacientes Registados';

  @override
  String get adminPatientsEmpty => 'Ainda não há pacientes registados.';

  @override
  String get profileLogout => 'Sair';
}
