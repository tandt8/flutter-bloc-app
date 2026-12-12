import 'package:equatable/equatable.dart';
import 'package:flutter_bloc_app/models/task_item.dart';

sealed class TaskEvent extends Equatable {
  const TaskEvent();

  @override
  List<Object?> get props => const [];
}

final class TaskStarted extends TaskEvent {
  const TaskStarted();
}

final class TaskAdded extends TaskEvent {
  const TaskAdded({
    required this.title,
    this.priority = TaskPriority.medium,
  });

  final String title;
  final TaskPriority priority;

  @override
  List<Object?> get props => [title, priority];
}

final class TaskToggled extends TaskEvent {
  const TaskToggled(this.taskId);

  final String taskId;

  @override
  List<Object?> get props => [taskId];
}

final class TaskDeleted extends TaskEvent {
  const TaskDeleted(this.taskId);

  final String taskId;

  @override
  List<Object?> get props => [taskId];
}

final class TaskFilterChanged extends TaskEvent {
  const TaskFilterChanged(this.filter);

  final TaskFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class TaskCompletedCleared extends TaskEvent {
  const TaskCompletedCleared();
}

final class TaskUndoRequested extends TaskEvent {
  const TaskUndoRequested();
}
