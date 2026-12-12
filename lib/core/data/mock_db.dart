import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import 'models.dart';

/// In-memory database loaded from assets/mock_data/*.json.
///
/// Changes live only for the app run. The Api repositories will replace this
/// class later (docs/06-architecture.md); screens never touch JSON directly.
class MockDb {
  MockDb._();

  /// "Today" in the mock data (docs: README §mock data).
  static final today = DateTime.parse('2026-12-09T10:00:00+03:00');
  static const currentYear = '2026-2027';
  static const currentSemester = 1;
  static const maxAbsenceRate = 0.25;
  static const demoPassword = '123456';

  late final Map<String, Department> departments;
  late final Map<String, Student> students;
  late final Map<String, StaffMember> staff;
  late final Map<String, Course> courses;
  late final Map<String, PracticalSection> sections;
  late final List<Enrollment> enrollments;
  late final List<AttendanceSession> sessions;
  late final List<AttendanceRecord> records;
  late final List<GradeEntry> grades;
  late final List<StudentRequest> requests;

  final _random = Random();
  int _seq = 0;

  static Future<MockDb> load() async {
    Future<List<Json>> read(String name) async {
      final raw = await rootBundle.loadString('assets/mock_data/$name.json');
      return (jsonDecode(raw) as List).cast<Json>();
    }

    final db = MockDb._();
    db.departments = {for (final j in await read('departments')) j['id']: Department.fromJson(j)};
    db.students = {for (final j in await read('students')) j['id']: Student.fromJson(j)};
    db.staff = {
      for (final j in await read('doctors')) j['id']: StaffMember.fromJson(j, UserRole.doctor),
      for (final j in await read('teaching_assistants')) j['id']: StaffMember.fromJson(j, UserRole.teachingAssistant),
    };
    db.courses = {for (final j in await read('courses')) j['id']: Course.fromJson(j)};
    db.sections = {for (final j in await read('practical_sections')) j['id']: PracticalSection.fromJson(j)};
    db.enrollments = [for (final j in await read('enrollments')) Enrollment.fromJson(j)];
    db.sessions = [for (final j in await read('attendance_sessions')) AttendanceSession.fromJson(j)];
    // The session left "open" in the data has a long-expired QR; treat it as closed.
    for (final s in db.sessions.where((s) => s.status == SessionStatus.open)) {
      s.status = SessionStatus.closed;
    }
    db.records = [for (final j in await read('attendance_records')) AttendanceRecord.fromJson(j)];
    db.grades = [for (final j in await read('grades')) GradeEntry.fromJson(j)];
    // Only the practical-retake request type is in scope (make-up sessions were dropped).
    db.requests = [
      for (final j in await read('requests'))
        if (j['type'] == 'practicalRetake') StudentRequest.fromJson(j),
    ];
    return db;
  }

  String _id(String prefix) => '${prefix}_local_${++_seq}';
  String _nonce() => List.generate(16, (_) => _random.nextInt(16).toRadixString(16)).join();

  // ---------------------------------------------------------------- auth

  /// Returns the user id for valid demo credentials, otherwise null.
  String? authenticate(UserRole role, String loginId, String password) {
    if (password != demoPassword) return null;
    final id = loginId.trim().toUpperCase();
    if (role == UserRole.student) {
      return students.values.where((s) => s.universityId == id).firstOrNull?.id;
    }
    return staff.values.where((s) => s.role == role && s.employeeId == id).firstOrNull?.id;
  }

  // ---------------------------------------------------------------- lookups

  Course course(String id) => courses[id]!;
  Student student(String id) => students[id]!;
  StaffMember staffMember(String id) => staff[id]!;
  String departmentName(String id) => departments[id]?.nameAr ?? '';

  List<Enrollment> currentEnrollmentsOf(String studentId) => enrollments
      .where(
        (e) =>
            e.studentId == studentId &&
            e.academicYear == currentYear &&
            e.semester == currentSemester &&
            e.status == 'active',
      )
      .toList();

  /// Courses that a staff member is responsible for (doctor) or teaches a section of (TA).
  List<Course> coursesOfStaff(String staffId) {
    final member = staff[staffId]!;
    if (member.role == UserRole.doctor) {
      return courses.values.where((c) => c.doctorId == staffId && _hasCurrentEnrollment(c.id)).toList();
    }
    final ids = sections.values
        .where((s) => s.teachingAssistantId == staffId && s.academicYear == currentYear)
        .map((s) => s.courseId)
        .toSet();
    return [for (final id in ids) courses[id]!];
  }

  bool _hasCurrentEnrollment(String courseId) =>
      enrollments.any((e) => e.courseId == courseId && e.academicYear == currentYear);

  List<PracticalSection> sectionsOf(String courseId, {String? taId}) =>
      sections.values
          .where(
            (s) =>
                s.courseId == courseId &&
                s.academicYear == currentYear &&
                (taId == null || s.teachingAssistantId == taId),
          )
          .toList()
        ..sort((a, b) => a.nameAr.compareTo(b.nameAr));

  /// Students of a course, optionally limited to a practical section.
  List<Enrollment> courseRoster(String courseId, {String? sectionId}) =>
      enrollments
          .where(
            (e) =>
                e.courseId == courseId &&
                e.academicYear == currentYear &&
                e.status == 'active' &&
                (sectionId == null || e.practicalSectionId == sectionId),
          )
          .toList()
        ..sort((a, b) => student(a.studentId).fullName.compareTo(student(b.studentId).fullName));

  // ---------------------------------------------------------------- attendance

  List<AttendanceSession> sessionsOfCourse(String courseId, {String? taId}) {
    final taSections = taId == null ? null : sectionsOf(courseId, taId: taId).map((s) => s.id).toSet();
    return sessions
        .where(
          (s) =>
              s.courseId == courseId &&
              s.academicYear == currentYear &&
              (taSections == null || taSections.contains(s.practicalSectionId)),
        )
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  AttendanceSession session(String id) => sessions.firstWhere((s) => s.id == id);

  List<AttendanceRecord> recordsOf(String sessionId) => records.where((r) => r.sessionId == sessionId).toList();

  /// Students expected in a session: the section roster, or the whole course for a lecture.
  List<Enrollment> expectedIn(AttendanceSession s) =>
      courseRoster(s.courseId, sectionId: s.type == SessionType.practical ? s.practicalSectionId : null);

  AttendanceSummary summaryFor(String studentId, String courseId) {
    final ids = sessions
        .where((s) => s.courseId == courseId && s.academicYear == currentYear && s.status == SessionStatus.closed)
        .map((s) => s.id)
        .toSet();
    final mine = records.where((r) => r.studentId == studentId && ids.contains(r.sessionId)).toList();
    return AttendanceSummary(total: mine.length, present: mine.where((r) => r.isPresent).length, records: mine);
  }

  AttendanceSession openSession({
    required String courseId,
    required String conductorId,
    required SessionType type,
    String? sectionId,
    int validityMinutes = 10,
  }) {
    final now = DateTime.now();
    final count = sessions.where((s) => s.courseId == courseId && s.type == type).length + 1;
    final section = sectionId == null ? null : sections[sectionId];
    final session = AttendanceSession(
      id: _id('ses'),
      courseId: courseId,
      practicalSectionId: sectionId,
      type: type,
      title: type == SessionType.lecture ? 'المحاضرة $count' : 'جلسة عملي $count — ${section?.nameAr ?? ''}',
      location: section?.location ?? 'مدرج 1',
      academicYear: currentYear,
      conductorId: conductorId,
      startedAt: now,
      qrValidityMinutes: validityMinutes,
      qrNonce: _nonce(),
      qrExpiresAt: now.add(Duration(minutes: validityMinutes)),
      status: SessionStatus.open,
    );
    sessions.add(session);
    return session;
  }

  void regenerateQr(AttendanceSession s) {
    s.qrNonce = _nonce();
    s.qrExpiresAt = DateTime.now().add(Duration(minutes: s.qrValidityMinutes));
  }

  /// Closes the session and marks everyone who did not check in as absent.
  void closeSession(AttendanceSession s) {
    s.status = SessionStatus.closed;
    s.qrExpiresAt = DateTime.now();
    final recorded = recordsOf(s.id).map((r) => r.studentId).toSet();
    for (final e in expectedIn(s)) {
      if (!recorded.contains(e.studentId)) {
        records.add(
          AttendanceRecord(
            id: _id('att'),
            sessionId: s.id,
            studentId: e.studentId,
            status: 'absent',
            method: 'system',
            recordedAt: DateTime.now(),
          ),
        );
      }
    }
  }

  void setAttendance(AttendanceSession s, String studentId, {required bool present}) {
    final existing = records.where((r) => r.sessionId == s.id && r.studentId == studentId).firstOrNull;
    final status = present ? 'present' : 'absent';
    if (existing == null) {
      records.add(
        AttendanceRecord(
          id: _id('att'),
          sessionId: s.id,
          studentId: studentId,
          status: status,
          method: 'manual',
          recordedAt: DateTime.now(),
        ),
      );
    } else {
      existing
        ..status = status
        ..method = 'manual'
        ..recordedAt = DateTime.now();
    }
  }

  /// Open sessions the student is expected in (used by the simulated scanner).
  List<AttendanceSession> openSessionsFor(String studentId) => sessions
      .where((s) => s.status == SessionStatus.open && expectedIn(s).any((e) => e.studentId == studentId))
      .toList();

  CheckInResult checkIn(String studentId, String qrPayload) {
    final parts = qrPayload.split('|');
    if (parts.length != 3 || parts[0] != 'UG1') return CheckInResult.invalid;
    final s = sessions.where((x) => x.id == parts[1]).firstOrNull;
    if (s == null || s.qrNonce != parts[2]) return CheckInResult.invalid;
    if (!s.isQrValid(DateTime.now())) return CheckInResult.expired;
    if (!expectedIn(s).any((e) => e.studentId == studentId)) return CheckInResult.notEnrolled;
    if (records.any((r) => r.sessionId == s.id && r.studentId == studentId)) {
      return CheckInResult.alreadyRecorded;
    }
    records.add(
      AttendanceRecord(
        id: _id('att'),
        sessionId: s.id,
        studentId: studentId,
        status: 'present',
        method: 'qr',
        recordedAt: DateTime.now(),
      ),
    );
    return CheckInResult.success;
  }

  // ---------------------------------------------------------------- grades

  List<GradeEntry> publishedGradesOf(String studentId) =>
      grades.where((g) => g.studentId == studentId && g.isPublished).toList();

  GradeEntry gradeFor(Enrollment e) {
    final g = grades.where((g) => g.enrollmentId == e.id).firstOrNull;
    if (g != null) return g;
    final created = GradeEntry.empty(e);
    grades.add(created);
    return created;
  }

  // ---------------------------------------------------------------- requests

  List<StudentRequest> requestsOf(String studentId) =>
      requests.where((r) => r.studentId == studentId).toList()..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

  /// Current-term enrollments in practical courses with no open retake request.
  List<Enrollment> retakeEligible(String studentId) => currentEnrollmentsOf(studentId)
      .where(
        (e) =>
            course(e.courseId).hasPractical &&
            !requests.any(
              (r) =>
                  r.studentId == studentId &&
                  r.courseId == e.courseId &&
                  (r.status == RequestStatus.submitted || r.status == RequestStatus.underReview),
            ),
      )
      .toList();

  StudentRequest submitRetake({
    required String studentId,
    required String courseId,
    required String retakeReason,
    required String reason,
    String? attachmentName,
  }) {
    final now = DateTime.now();
    final number = (requests.length + 100).toString().padLeft(6, '0');
    final r = StudentRequest(
      id: _id('req'),
      referenceNumber: 'OW-2026-$number',
      studentId: studentId,
      courseId: courseId,
      reason: reason,
      retakeReason: retakeReason,
      attachmentName: attachmentName,
      status: RequestStatus.submitted,
      submittedAt: now,
      history: [StatusChange(RequestStatus.submitted, now)],
    );
    requests.add(r);
    return r;
  }

  /// Mock-only stand-in for the future Admin role.
  void changeRequestStatus(StudentRequest r, RequestStatus status, {String? note}) {
    r.status = status;
    r.decisionNote = note ?? r.decisionNote;
    r.history.add(StatusChange(status, DateTime.now(), note));
  }
}

class AttendanceSummary {
  const AttendanceSummary({required this.total, required this.present, required this.records});
  final int total;
  final int present;
  final List<AttendanceRecord> records;

  int get absent => total - present;
  double get absenceRate => total == 0 ? 0 : absent / total;
  double get attendanceRate => total == 0 ? 1 : present / total;
  bool get overLimit => absenceRate > MockDb.maxAbsenceRate;
  bool get nearLimit => !overLimit && absenceRate >= MockDb.maxAbsenceRate * 0.7;
}

enum CheckInResult { success, invalid, expired, notEnrolled, alreadyRecorded }
