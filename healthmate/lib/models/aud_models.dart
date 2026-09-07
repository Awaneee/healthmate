class AudUser {
  final String id;
  final String email;
  final String name;

  const AudUser({required this.id, required this.email, required this.name});

  factory AudUser.fromJson(Map<String, dynamic> j) => AudUser(
        id: j['id'] as String,
        email: j['email'] as String,
        name: j['name'] as String? ?? '',
      );
}

class AudRole {
  final String workspace;
  final String role;

  const AudRole({required this.workspace, required this.role});

  factory AudRole.fromJson(Map<String, dynamic> j) => AudRole(
        workspace: j['workspace'] as String? ?? '',
        role: j['role'] as String? ?? '',
      );
}

class AudSession {
  final AudUser user;
  final List<AudRole> roles;
  final List<String> permissions;

  const AudSession({required this.user, required this.roles, required this.permissions});

  factory AudSession.fromJson(Map<String, dynamic> j) {
    final access = j['access'] as Map<String, dynamic>? ?? {};
    final rawRoles = access['roles'] as List<dynamic>? ?? [];
    final rawPerms = access['permissions'] as List<dynamic>? ?? [];
    return AudSession(
      user: AudUser.fromJson(j['user'] as Map<String, dynamic>),
      roles: rawRoles.map((r) => AudRole.fromJson(r as Map<String, dynamic>)).toList(),
      permissions: rawPerms.map((p) => p.toString()).toList(),
    );
  }

  bool get isPatient => roles.any((r) => r.role == 'PATIENT');
  bool get isClinician => roles.any((r) => r.role == 'CLINICIAN');
  bool get isAdmin => roles.any((r) => r.role == 'ADMIN');
}

class AudCheckInPeriod {
  final String periodId;
  final String periodStartAt;
  final String periodEndAt;
  final String? openAt;
  final String? effectiveDueAt;
  final String? status;
  final String? displayRecallStartDate;
  final String? displayRecallEndDate;

  const AudCheckInPeriod({
    required this.periodId,
    required this.periodStartAt,
    required this.periodEndAt,
    this.openAt,
    this.effectiveDueAt,
    this.status,
    this.displayRecallStartDate,
    this.displayRecallEndDate,
  });

  factory AudCheckInPeriod.fromJson(Map<String, dynamic> j) => AudCheckInPeriod(
        periodId: j['periodId'] as String? ?? '',
        periodStartAt: j['periodStartAt'] as String? ?? '',
        periodEndAt: j['periodEndAt'] as String? ?? '',
        openAt: j['openAt'] as String?,
        effectiveDueAt: j['effectiveDueAt'] as String?,
        status: j['status'] as String?,
        displayRecallStartDate: j['displayRecallStartDate'] as String?,
        displayRecallEndDate: j['displayRecallEndDate'] as String?,
      );
}

class AudCheckInHistoryItem {
  final String? assessmentId;
  final AudCheckInPeriod period;
  final String? completionStatus;
  final String? submittedAt;
  final bool hasDraft;
  final bool correctionAvailable;

  const AudCheckInHistoryItem({
    this.assessmentId,
    required this.period,
    this.completionStatus,
    this.submittedAt,
    required this.hasDraft,
    required this.correctionAvailable,
  });

  factory AudCheckInHistoryItem.fromJson(Map<String, dynamic> j) => AudCheckInHistoryItem(
        assessmentId: j['assessmentId'] as String?,
        period: AudCheckInPeriod.fromJson(j['period'] as Map<String, dynamic>? ?? {}),
        completionStatus: j['completionStatus'] as String?,
        submittedAt: j['submittedAt'] as String?,
        hasDraft: j['hasDraft'] as bool? ?? false,
        correctionAvailable: j['correctionAvailable'] as bool? ?? false,
      );
}

class _AudPrimaryAction {
  final String kind;
  final String label;
  final String href;
  final String? supportingText;

  const _AudPrimaryAction({
    required this.kind,
    required this.label,
    required this.href,
    this.supportingText,
  });

  factory _AudPrimaryAction.fromJson(Map<String, dynamic> j) => _AudPrimaryAction(
        kind: j['kind'] as String? ?? '',
        label: j['label'] as String? ?? '',
        href: j['href'] as String? ?? '',
        supportingText: j['supportingText'] as String?,
      );
}

class _AudCheckInStatus {
  final String availability;
  final AudCheckInPeriod? period;
  final String? assessmentId;
  final String? completionStatus;

  const _AudCheckInStatus({
    required this.availability,
    this.period,
    this.assessmentId,
    this.completionStatus,
  });

  factory _AudCheckInStatus.fromJson(Map<String, dynamic> j) => _AudCheckInStatus(
        availability: j['availability'] as String? ?? 'NOT_ACTIVATED',
        period: j['period'] != null
            ? AudCheckInPeriod.fromJson(j['period'] as Map<String, dynamic>)
            : null,
        assessmentId: j['assessmentId'] as String?,
        completionStatus: j['completionStatus'] as String?,
      );
}

class _AudEngagement {
  final String state;
  final int? overdueDays;

  const _AudEngagement({required this.state, this.overdueDays});

  factory _AudEngagement.fromJson(Map<String, dynamic> j) => _AudEngagement(
        state: j['state'] as String? ?? '',
        overdueDays: j['overdueDays'] as int?,
      );
}

class AudHomeData {
  final String patientName;
  final _AudPrimaryAction primaryAction;
  final _AudCheckInStatus checkIn;
  final _AudEngagement engagement;

  const AudHomeData({
    required this.patientName,
    required this.primaryAction,
    required this.checkIn,
    required this.engagement,
  });

  String get primaryActionKind => primaryAction.kind;
  String get primaryActionLabel => primaryAction.label;
  String get primaryActionHref => primaryAction.href;
  String? get primaryActionSupportingText => primaryAction.supportingText;
  bool get checkInAvailable => checkIn.availability == 'READY' || checkIn.availability == 'IN_PROGRESS' || checkIn.availability == 'LATE';
  AudCheckInPeriod? get checkInPeriod => checkIn.period;
  String? get checkInAssessmentId => checkIn.assessmentId;
  String? get checkInCompletionStatus => checkIn.completionStatus;
  String get engagementState => engagement.state;
  int? get overdueDays => engagement.overdueDays;

  factory AudHomeData.fromJson(Map<String, dynamic> j) => AudHomeData(
        patientName: j['patientName'] as String? ?? '',
        primaryAction: _AudPrimaryAction.fromJson(
            j['primaryAction'] as Map<String, dynamic>? ?? {}),
        checkIn: _AudCheckInStatus.fromJson(
            j['checkIn'] as Map<String, dynamic>? ?? {}),
        engagement: _AudEngagement.fromJson(
            j['engagement'] as Map<String, dynamic>? ?? {}),
      );
}

class AudMonitoringData {
  final Map<String, dynamic> raw;

  const AudMonitoringData({required this.raw});

  factory AudMonitoringData.fromJson(Map<String, dynamic> j) =>
      AudMonitoringData(raw: j);
}

class AudSupportItem {
  final String resourceId;
  final String title;
  final String? summary;

  const AudSupportItem({required this.resourceId, required this.title, this.summary});

  factory AudSupportItem.fromJson(Map<String, dynamic> j) => AudSupportItem(
        resourceId: j['resourceId'] as String? ?? '',
        title: j['title'] as String? ?? '',
        summary: j['summary'] as String?,
      );
}

class AudClinicianQueueItem {
  final String caseId;
  final String patientName;
  final String status;
  final String? dueAt;

  const AudClinicianQueueItem({
    required this.caseId,
    required this.patientName,
    required this.status,
    this.dueAt,
  });

  factory AudClinicianQueueItem.fromJson(Map<String, dynamic> j) =>
      AudClinicianQueueItem(
        caseId: (j['caseId'] ?? j['reviewId'] ?? '') as String,
        patientName: j['patientName'] as String? ?? '',
        status: j['status'] as String? ?? '',
        dueAt: j['dueAt'] as String?,
      );
}
