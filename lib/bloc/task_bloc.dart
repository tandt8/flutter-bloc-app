import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bloc_app/bloc/task_event.dart';
import 'package:flutter_bloc_app/bloc/task_state.dart';
import 'package:flutter_bloc_app/models/task_item.dart';

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  TaskBloc({List<TaskItem>? initialTasks})
      : _nextId = (initialTasks?.length ?? 0) + 1,
        super(TaskState(tasks: initialTasks ?? const <TaskItem>[])) {
    on<TaskStarted>(_onStarted);
    on<TaskAdded>(_onAdded);
    on<TaskToggled>(_onToggled);
    on<TaskDeleted>(_onDeleted);
    on<TaskFilterChanged>(_onFilterChanged);
    on<TaskCompletedCleared>(_onCompletedCleared);
    on<TaskUndoRequested>(_onUndoRequested);
  }

  int _nextId;

  static const List<TaskItem> seedTasks = <TaskItem>[
    TaskItem(
      id: 'task-1',
      title: 'Configure BlocProvider and BlocObserver',
      priority: TaskPriority.high,
      isCompleted: true,
    ),
    TaskItem(
      id: 'task-2',
      title: 'Implement Equatable TaskEvent and TaskState',
      priority: TaskPriority.high,
    ),
    TaskItem(
      id: 'task-3',
      title: 'Verify state transitions with bloc_test',
      priority: TaskPriority.medium,
    ),
    TaskItem(
      id: 'task-4',
      title: 'Polish Flutter Web responsive dashboard',
      priority: TaskPriority.low,
    ),
  ];

  void _onStarted(TaskStarted event, Emitter<TaskState> emit) {
    if (state.tasks.isNotEmpty) {
      return;
    }
    _nextId = seedTasks.length + 1;
    emit(
      state.copyWith(
        tasks: seedTasks,
        lastAction: 'Loaded ${seedTasks.length} starter tasks',
      ),
    );
  }

  void _onAdded(TaskAdded event, Emitter<TaskState> emit) {
    final trimmed = event.title.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final newTask = TaskItem(
      id: 'task-${_nextId++}',
      title: trimmed,
      priority: event.priority,
    );
    emit(
      state.copyWith(
        tasks: <TaskItem>[newTask, ...state.tasks],
        history: _pushHistory(state.tasks),
        lastAction: 'Added "$trimmed"',
      ),
    );
  }

  void _onToggled(TaskToggled event, Emitter<TaskState> emit) {
    final updated = state.tasks.map((task) {
      if (task.id != event.taskId) {
        return task;
      }
      return task.copyWith(isCompleted: !task.isCompleted);
    }).toList();

    emit(
      state.copyWith(
        tasks: updated,
        history: _pushHistory(state.tasks),
        lastAction: 'Toggled ${event.taskId}',
      ),
    );
  }

  void _onDeleted(TaskDeleted event, Emitter<TaskState> emit) {
    final updated =
        state.tasks.where((task) => task.id != event.taskId).toList();
    if (updated.length == state.tasks.length) {
      return;
    }
    emit(
      state.copyWith(
        tasks: updated,
        history: _pushHistory(state.tasks),
        lastAction: 'Deleted ${event.taskId}',
      ),
    );
  }

  void _onFilterChanged(TaskFilterChanged event, Emitter<TaskState> emit) {
    emit(
      state.copyWith(
        filter: event.filter,
        lastAction: 'Filter: ${event.filter.name}',
      ),
    );
  }

  void _onCompletedCleared(
    TaskCompletedCleared event,
    Emitter<TaskState> emit,
  ) {
    final remaining =
        state.tasks.where((task) => !task.isCompleted).toList();
    if (remaining.length == state.tasks.length) {
      return;
    }
    emit(
      state.copyWith(
        tasks: remaining,
        history: _pushHistory(state.tasks),
        lastAction: 'Cleared completed tasks',
      ),
    );
  }

  void _onUndoRequested(TaskUndoRequested event, Emitter<TaskState> emit) {
    if (state.history.isEmpty) {
      return;
    }
    final previous = state.history.last;
    final remainingHistory =
        state.history.sublist(0, state.history.length - 1);
    emit(
      state.copyWith(
        tasks: previous,
        history: remainingHistory,
        lastAction: 'Undid last change',
      ),
    );
  }

  List<List<TaskItem>> _pushHistory(List<TaskItem> snapshot) {
    final next = <List<TaskItem>>[...state.history, snapshot];
    return next.length > 20 ? next.sublist(next.length - 20) : next;
  }
}
