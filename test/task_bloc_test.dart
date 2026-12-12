import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc_app/bloc/task_bloc.dart';
import 'package:flutter_bloc_app/bloc/task_event.dart';
import 'package:flutter_bloc_app/bloc/task_state.dart';
import 'package:flutter_bloc_app/models/task_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaskBloc', () {
    blocTest<TaskBloc, TaskState>(
      'loads starter tasks when TaskStarted is dispatched',
      build: TaskBloc.new,
      act: (bloc) => bloc.add(const TaskStarted()),
      expect: () => [
        isA<TaskState>()
            .having((s) => s.tasks.length, 'tasks.length', 4)
            .having((s) => s.completedCount, 'completedCount', 1)
            .having((s) => s.activeCount, 'activeCount', 3),
      ],
    );

    blocTest<TaskBloc, TaskState>(
      'adds a task and supports undo',
      build: TaskBloc.new,
      act: (bloc) => bloc
        ..add(const TaskAdded(title: 'Ship BLoC demo', priority: TaskPriority.high))
        ..add(const TaskUndoRequested()),
      expect: () => [
        isA<TaskState>()
            .having((s) => s.tasks.length, 'tasks.length', 1)
            .having((s) => s.tasks.first.title, 'first.title', 'Ship BLoC demo')
            .having((s) => s.canUndo, 'canUndo', true),
        isA<TaskState>()
            .having((s) => s.tasks, 'tasks', isEmpty)
            .having((s) => s.canUndo, 'canUndo', false),
      ],
    );

    blocTest<TaskBloc, TaskState>(
      'toggles completion, filters active tasks, and clears completed',
      build: () => TaskBloc(
        initialTasks: const [
          TaskItem(id: 'task-1', title: 'Write BLoC', priority: TaskPriority.high),
          TaskItem(id: 'task-2', title: 'Write tests', priority: TaskPriority.low),
        ],
      ),
      act: (bloc) => bloc
        ..add(const TaskToggled('task-1'))
        ..add(const TaskFilterChanged(TaskFilter.active))
        ..add(const TaskCompletedCleared()),
      expect: () => [
        isA<TaskState>().having((s) => s.completedCount, 'completedCount', 1),
        isA<TaskState>()
            .having((s) => s.filter, 'filter', TaskFilter.active)
            .having((s) => s.filteredTasks.length, 'filteredTasks.length', 1),
        isA<TaskState>()
            .having((s) => s.tasks.length, 'tasks.length', 1)
            .having((s) => s.tasks.first.id, 'remaining id', 'task-2'),
      ],
    );
  });
}
