// Domain models for the mock data in assets/mock_data/.
// Field names follow docs/05-data-model.md and docs/diagrams/erd.puml.

typedef Json = Map<String, dynamic>;

enum UserRole { student, doctor, teachingAssistant }

extension UserRoleX on UserRole {
  String get labelAr => switch (this) {
    UserRole.student => 'طالب',
    UserRole.doctor => 'دكتور',
    UserRole.teachingAssistant => 'معيد',
  };
  bool get isStaff => this != UserRole.student;
}

class Department {
  Department.fromJson(Json j) : id = j['id'], code = j['code'], nameAr = j['nameAr'];
  final String id;
  final String code;
  final String nameAr;
}

class Student {
  Student.fromJson(Json j)
    : id = j['id'],
      universityId = j['universityId'],
      fullName = j['fullName'],
      departmentId = j['departmentId'],
      studyYear = j['studyYear'],
      email = j['email'];
  final String id;
  final String universityId;
  final String fullName;
  final String departmentId;
  final int studyYear;
  final String? email;
}

/// A doctor or a teaching assistant.
class StaffMember {
  StaffMember.fromJson(Json j, this.role)
    : id = j['id'],
      employeeId = j['employeeId'],
      fullName = j['fullName'],
      departmentId = j['departmentId'],
      academicTitle = j['academicTitle'];
  final String id;
  final String employeeId;
  final String fullName;
  final String departmentId;
  final String? academicTitle;
  final UserRole role;

  String get titledName => switch (role) {
    UserRole.doctor => 'د. $fullName',
    _ => 'م. $fullName',
  };

  String get titleAr => switch (academicTitle) {
    'professor' => 'أستاذ',
    'associateProfessor' => 'أستاذ مشارك',
    'assistantProfessor' => 'أستاذ مساعد',
    'lecturer' => 'مدرّس',
    _ => role == UserRole.teachingAssistant ? 'معيد' : 'عضو هيئة تدريسية',
  };
}

class Course {
  Course.fromJson(Json j)
    : id = j['id'],
      code = j['code'],
      nameAr = j['nameAr'],
      departmentId = j['departmentId'],
      studyYear = j['studyYear'],
      semester = j['semester'],
      hasPractical = j['hasPractical'],
      practicalMaxMark = j['practicalMaxMark'] ?? 30,
      theoryMaxMark = j['theoryMaxMark'] ?? 70,
      doctorId = j['doctorId'];
  final String id;
  final String code;
  final String nameAr;
  final String departmentId;
  final int studyYear;
  final int semester;
  final bool hasPractical;
  final int practicalMaxMark;
  final int theoryMaxMark;
  final String doctorId;
}

class PracticalSection {
  PracticalSection.fromJson(Json j)
    : id = j['id'],
      courseId = j['courseId'],
      academicYear = j['academicYear'],
      nameAr = j['nameAr'],
      teachingAssistantId = j['teachingAssistantId'],
      location = j['location'];
  final String id;
  final String courseId;
  final String academicYear;
  final String nameAr;
  final String? teachingAssistantId;
  final String? location;
}

class Enrollment {
  Enrollment.fromJson(Json j)
    : id = j['id'],
      studentId = j['studentId'],
      courseId = j['courseId'],
      academicYear = j['academicYear'],
      semester = j['semester'],
      status = j['status'],
      practicalSectionId = j['practicalSectionId'];
  final String id;
  final String studentId;
  final String courseId;
  final String academicYear;
  final int semester;
  final String status;
  String? practicalSectionId;
}

enum SessionType { lecture, practical }

enum SessionStatus { open, closed, cancelled }

class AttendanceSession {
  AttendanceSession({
    required this.id,
    required this.courseId,
    required this.practicalSectionId,
    required this.type,
    required this.title,
    required this.location,
    required this.academicYear,
    required this.conductorId,
    required this.startedAt,
    required this.qrValidityMinutes,
    required this.qrNonce,
    required this.qrExpiresAt,
    required this.status,
  });

  AttendanceSession.fromJson(Json j)
    : id = j['id'],
      courseId = j['courseId'],
      practicalSectionId = j['practicalSectionId'],
      type = j['type'] == 'practical' ? SessionType.practical : SessionType.lecture,
      title = j['title'],
      location = j['location'],
      academicYear = j['academicYear'],
      conductorId = j['conductorId'],
      startedAt = DateTime.parse(j['startedAt']),
      qrValidityMinutes = j['qrValidityMinutes'] ?? 10,
      qrNonce = j['qrNonce'],
      qrExpiresAt = j['qrExpiresAt'] == null ? null : DateTime.parse(j['qrExpiresAt']),
      status = SessionStatus.values.byName(j['status']);

  final String id;
  final String courseId;
  final String? practicalSectionId;
  final SessionType type;
  final String title;
  final String? location;
  final String academicYear;
  final String conductorId;
  final DateTime startedAt;
  final int qrValidityMinutes;
  String? qrNonce;
  DateTime? qrExpiresAt;
  SessionStatus status;

  String get qrPayload => 'UG1|$id|$qrNonce';
  bool isQrValid(DateTime now) => status == SessionStatus.open && qrExpiresAt != null && now.isBefore(qrExpiresAt!);
}

class AttendanceRecord {
  AttendanceRecord({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.status,
    required this.method,
    required this.recordedAt,
  });

  AttendanceRecord.fromJson(Json j)
    : id = j['id'],
      sessionId = j['sessionId'],
      studentId = j['studentId'],
      status = j['status'],
      method = j['method'],
      recordedAt = DateTime.parse(j['recordedAt']);

  final String id;
  final String sessionId;
  final String studentId;
  String status; // present | absent
  String method; // qr | manual | system
  DateTime recordedAt;

  bool get isPresent => status == 'present';
}

class GradeEntry {
  GradeEntry.fromJson(Json j)
    : id = j['id'],
      enrollmentId = j['enrollmentId'],
      studentId = j['studentId'],
      courseId = j['courseId'],
      academicYear = j['academicYear'],
      semester = j['semester'],
      practicalMark = (j['practicalMark'] as num?)?.toDouble(),
      theoryMark = (j['theoryMark'] as num?)?.toDouble(),
      status = j['status'],
      practicalApprovalStatus = j['practicalApprovalStatus'];

  GradeEntry.empty(Enrollment e)
    : id = 'grd_new_${e.id}',
      enrollmentId = e.id,
      studentId = e.studentId,
      courseId = e.courseId,
      academicYear = e.academicYear,
      semester = e.semester,
      status = 'draft';

  final String id;
  final String enrollmentId;
  final String studentId;
  final String courseId;
  final String academicYear;
  final int semester;
  double? practicalMark;
  double? theoryMark;
  String status; // draft | published
  String? practicalApprovalStatus; // pendingApproval | approved | returned

  bool get isPublished => status == 'published';
  double? get total => practicalMark == null && theoryMark == null ? null : (practicalMark ?? 0) + (theoryMark ?? 0);
}

enum RequestStatus { submitted, underReview, approved, rejected, cancelled }

extension RequestStatusX on RequestStatus {
  String get labelAr => switch (this) {
    RequestStatus.submitted => 'مُرسل',
    RequestStatus.underReview => 'قيد المراجعة',
    RequestStatus.approved => 'مقبول',
    RequestStatus.rejected => 'مرفوض',
    RequestStatus.cancelled => 'ملغى',
  };
}

class StatusChange {
  StatusChange(this.status, this.at, [this.note]);
  final RequestStatus status;
  final DateTime at;
  final String? note;
}

class StudentRequest {
  StudentRequest({
    required this.id,
    required this.referenceNumber,
    required this.studentId,
    required this.courseId,
    required this.reason,
    required this.retakeReason,
    required this.attachmentName,
    required this.status,
    required this.submittedAt,
    required this.history,
  });

  factory StudentRequest.fromJson(Json j) {
    final history = [
      for (final h in (j['statusHistory'] as List? ?? const []))
        StatusChange(RequestStatus.values.byName(h['status']), DateTime.parse(h['at']), h['note']),
    ];
    final attachments = j['attachments'] as List? ?? const [];
    return StudentRequest(
      id: j['id'],
      referenceNumber: j['referenceNumber'],
      studentId: j['studentId'],
      courseId: j['courseId'],
      reason: j['reason'],
      retakeReason: (j['payload'] as Json?)?['retakeReason'] ?? 'failed',
      attachmentName: attachments.isEmpty ? null : attachments.first['fileName'],
      status: RequestStatus.values.byName(j['status']),
      submittedAt: history.isEmpty ? DateTime.parse(j['createdAt']) : history.first.at,
      history: history,
    )..decisionNote = j['decisionNote'];
  }

  final String id;
  final String referenceNumber;
  final String studentId;
  final String courseId;
  final String reason;
  final String retakeReason; // failed | improvement
  final String? attachmentName;
  RequestStatus status;
  final DateTime submittedAt;
  final List<StatusChange> history;
  String? decisionNote;
}
