import 'package:flutter_test/flutter_test.dart';
import 'package:notester/data/services/notification_service.dart';
import 'package:notester/presentation/cubits/reminder/reminder_cubit.dart';
import 'package:notester/presentation/cubits/reminder/reminder_state.dart';

class FakeNotificationService implements NotificationService {
  final List<Map<String, dynamic>> scheduledReminders = [];
  final List<int> cancelledReminders = [];
  bool shouldThrow = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (shouldThrow) {
      throw Exception('Failed to show notification');
    }
    scheduledReminders.add({
      'id': id,
      'title': title,
      'body': body,
      'type': 'immediate',
    });
  }

  @override
  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (shouldThrow) {
      throw Exception('Failed to schedule reminder');
    }
    scheduledReminders.add({
      'id': id,
      'title': title,
      'body': body,
      'scheduledDate': scheduledDate,
    });
  }

  @override
  Future<void> cancelReminder(int id) async {
    if (shouldThrow) {
      throw Exception('Failed to cancel reminder');
    }
    cancelledReminders.add(id);
    scheduledReminders.removeWhere((item) => item['id'] == id);
  }

  @override
  Future<void> cancelAll() async {
    scheduledReminders.clear();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReminderCubit', () {
    late ReminderCubit cubit;
    late FakeNotificationService notificationService;

    setUp(() {
      notificationService = FakeNotificationService();
      cubit = ReminderCubit(notificationService: notificationService);
    });

    tearDown(() {
      cubit.close();
    });

    test('initial state is ReminderInitial', () {
      expect(cubit.state, equals(const ReminderInitial()));
    });

    test('loadReminder sets ReminderSet when date is provided', () {
      final date = DateTime(2026, 8, 10, 14, 30);
      cubit.loadReminder(date);
      expect(cubit.state, equals(ReminderSet(scheduledDate: date)));
    });

    test('loadReminder sets ReminderCleared when date is null', () {
      cubit.loadReminder(null);
      expect(cubit.state, equals(const ReminderCleared()));
    });

    test('setReminder schedules notification and emits ReminderSet', () async {
      final date = DateTime(2026, 8, 10, 14, 30);
      await cubit.setReminder(
        notificationId: 101,
        title: 'Test Title',
        body: 'Test Body',
        scheduledDate: date,
      );

      expect(notificationService.scheduledReminders.length, equals(1));
      expect(notificationService.scheduledReminders.first['id'], equals(101));
      expect(cubit.state, equals(ReminderSet(scheduledDate: date)));
    });

    test('cancelReminder cancels notification and emits ReminderCleared', () async {
      final date = DateTime(2026, 8, 10, 14, 30);
      await cubit.setReminder(
        notificationId: 101,
        title: 'Test Title',
        body: 'Test Body',
        scheduledDate: date,
      );

      await cubit.cancelReminder(notificationId: 101);

      expect(notificationService.cancelledReminders, contains(101));
      expect(cubit.state, equals(const ReminderCleared()));
    });

    test('setReminder emits ReminderError when service throws exception', () async {
      notificationService.shouldThrow = true;
      final date = DateTime(2026, 8, 10, 14, 30);

      await cubit.setReminder(
        notificationId: 101,
        title: 'Test Title',
        body: 'Test Body',
        scheduledDate: date,
      );

      expect(cubit.state, isA<ReminderError>());
      final errorState = cubit.state as ReminderError;
      expect(errorState.message, contains('Failed to schedule reminder'));
    });
  });
}
