import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notester/core/service_locator.dart';
import 'package:notester/data/services/notification_service.dart';
import 'package:notester/presentation/cubits/reminder/reminder_state.dart';

/// Cubit managing date/time picking, setting reminders, cancelling reminders,
/// and dispatching to [NotificationService].
class ReminderCubit extends Cubit<ReminderState> {
  final NotificationService notificationService;

  ReminderCubit({NotificationService? notificationService})
      : notificationService =
            notificationService ?? getIt<NotificationService>(),
        super(const ReminderInitial());

  /// Initializes cubit with an existing reminder date time.
  void loadReminder(DateTime? initialReminder) {
    if (initialReminder != null) {
      emit(ReminderSet(scheduledDate: initialReminder));
    } else {
      emit(const ReminderCleared());
    }
  }

  /// Schedules a reminder notification and updates cubit state.
  Future<void> setReminder({
    required int notificationId,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    try {
      emit(ReminderLoading(reminderDateTime: state.reminderDateTime));
      await notificationService.scheduleReminder(
        id: notificationId,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
      );
      emit(ReminderSet(scheduledDate: scheduledDate));
    } catch (e) {
      emit(ReminderError(
        message: e.toString(),
        reminderDateTime: state.reminderDateTime,
      ));
    }
  }

  /// Cancels a scheduled reminder notification and resets cubit state.
  Future<void> cancelReminder({required int notificationId}) async {
    try {
      emit(ReminderLoading(reminderDateTime: state.reminderDateTime));
      await notificationService.cancelReminder(notificationId);
      emit(const ReminderCleared());
    } catch (e) {
      emit(ReminderError(
        message: e.toString(),
        reminderDateTime: state.reminderDateTime,
      ));
    }
  }

  /// Helper to pick date and time using standard Flutter date/time pickers.
  static Future<DateTime?> pickDateTime(
    BuildContext context, {
    DateTime? initialDate,
  }) async {
    final now = DateTime.now();
    final firstDate = now;
    final initial = initialDate ?? now.add(const Duration(minutes: 30));

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate) ? firstDate : initial,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 10),
    );

    if (pickedDate == null || !context.mounted) return null;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );

    if (pickedTime == null) return null;

    return DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
  }
}
