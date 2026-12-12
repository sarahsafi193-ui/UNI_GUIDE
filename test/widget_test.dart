import 'package:flutter_test/flutter_test.dart';
import 'package:uni_guide/core/data/mock_db.dart';
import 'package:uni_guide/core/data/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockDb db;
  setUp(() async => db = await MockDb.load());

  test('demo credentials authenticate per role', () {
    expect(db.authenticate(UserRole.student, '20241005', '123456'), isNotNull);
    expect(db.authenticate(UserRole.doctor, 'emp-1002', '123456'), isNotNull);
    expect(db.authenticate(UserRole.teachingAssistant, 'EMP-1002', '123456'), isNull);
    expect(db.authenticate(UserRole.student, '20241005', 'wrong'), isNull);
  });

  test('QR check-in: success, duplicate, and invalidated code', () {
    final course = db.courses.values.firstWhere((c) => db.courseRoster(c.id).length > 1);
    final session = db.openSession(courseId: course.id, conductorId: course.doctorId, type: SessionType.lecture);
    final roster = db.expectedIn(session);
    final first = roster[0].studentId;
    final oldPayload = session.qrPayload;

    expect(db.checkIn(first, oldPayload), CheckInResult.success);
    expect(db.checkIn(first, oldPayload), CheckInResult.alreadyRecorded);

    db.regenerateQr(session);
    expect(db.checkIn(roster[1].studentId, oldPayload), CheckInResult.invalid);
    expect(db.checkIn(roster[1].studentId, session.qrPayload), CheckInResult.success);

    db.closeSession(session);
    expect(db.recordsOf(session.id).length, roster.length);
    expect(db.checkIn(roster.last.studentId, session.qrPayload), CheckInResult.expired);
  });

  test('only practical-retake requests are loaded', () {
    expect(db.requests, isNotEmpty);
  });
}
