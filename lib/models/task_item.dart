import 'package:equatable/equatable.dart';

enum TaskPriority { low, medium, high }

enum TaskFilter { all, active, completed }

class TaskItem extends Equatable {
  const TaskItem({
    required this.id,
    required this.title,
    required this.priority,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final TaskPriority priority;
  final bool isCompleted;

  TaskItem copyWith({
    String? id,
    String? title,
    TaskPriority? priority,
    bool? isCompleted,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  @override
  List<Object?> get props => [id, title, priority, isCompleted];
}
