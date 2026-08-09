import 'package:equatable/equatable.dart';

/// Base state for [ReminderCubit].
abstract class ReminderState extends Equatable {
  final DateTime? reminderDateTime;

  const ReminderState({this.reminderDateTime});

  @override
  List<Object?> get props => [reminderDateTime];
}

/// Initial state of the reminder cubit.
class ReminderInitial extends ReminderState {
  const ReminderInitial({super.reminderDateTime});
}

/// State indicating a reminder operation is in progress.
class ReminderLoading extends ReminderState {
  const ReminderLoading({super.reminderDateTime});
}

/// State indicating an active reminder is set.
class ReminderSet extends ReminderState {
  final DateTime scheduledDate;

  const ReminderSet({required this.scheduledDate})
      : super(reminderDateTime: scheduledDate);

  @override
  List<Object?> get props => [scheduledDate];
}

/// State indicating no reminder is set / reminder was cancelled.
class ReminderCleared extends ReminderState {
  const ReminderCleared() : super(reminderDateTime: null);
}

/// State indicating an error occurred while scheduling or cancelling a reminder.
class ReminderError extends ReminderState {
  final String message;

  const ReminderError({required this.message, super.reminderDateTime});

  @override
  List<Object?> get props => [message, reminderDateTime];
}
