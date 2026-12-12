import 'package:equatable/equatable.dart';
import 'package:flutter_bloc_app/models/task_item.dart';

class TaskState extends Equatable {
  const TaskState({
    this.tasks = const <TaskItem>[],
    this.filter = TaskFilter.all,
    this.history = const <List<TaskItem>>[],
    this.lastAction = 'Ready',
  });

  final List<TaskItem> tasks;
  final TaskFilter filter;
  final List<List<TaskItem>> history;
  final String lastAction;

  List<TaskItem> get filteredTasks {
    return switch (filter) {
      TaskFilter.all => tasks,
      TaskFilter.active => tasks.where((t) => !t.isCompleted).toList(),
      TaskFilter.completed => tasks.where((t) => t.isCompleted).toList(),
    };
  }

  int get completedCount => tasks.where((t) => t.isCompleted).length;

  int get activeCount => tasks.length - completedCount;

  double get completionRate =>
      tasks.isEmpty ? 0.0 : completedCount / tasks.length;

  bool get canUndo => history.isNotEmpty;

  TaskState copyWith({
    List<TaskItem>? tasks,
    TaskFilter? filter,
    List<List<TaskItem>>? history,
    String? lastAction,
  }) {
    return TaskState(
      tasks: tasks ?? this.tasks,
      filter: filter ?? this.filter,
      history: history ?? this.history,
      lastAction: lastAction ?? this.lastAction,
    );
  }

  @override
  String toString() =>
      'TaskState(total: ${tasks.length}, active: $activeCount, filter: ${filter.name}, action: $lastAction)';

  @override
  List<Object?> get props => [tasks, filter, history, lastAction];
}
