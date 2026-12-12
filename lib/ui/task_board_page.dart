import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bloc_app/bloc/app_bloc_observer.dart';
import 'package:flutter_bloc_app/bloc/task_bloc.dart';
import 'package:flutter_bloc_app/bloc/task_event.dart';
import 'package:flutter_bloc_app/bloc/task_state.dart';
import 'package:flutter_bloc_app/models/task_item.dart';

class TaskBoardPage extends StatefulWidget {
  const TaskBoardPage({super.key});

  @override
  State<TaskBoardPage> createState() => _TaskBoardPageState();
}

class _TaskBoardPageState extends State<TaskBoardPage> {
  final TextEditingController _controller = TextEditingController();
  TaskPriority _selectedPriority = TaskPriority.medium;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submitTask() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }
    context.read<TaskBloc>().add(
          TaskAdded(title: text, priority: _selectedPriority),
        );
    _controller.clear();
  }

  Color _priorityColor(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.high => const Color(0xFFEF4444),
      TaskPriority.medium => const Color(0xFFF59E0B),
      TaskPriority.low => const Color(0xFF10B981),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.bolt_rounded, color: Color(0xFF818CF8)),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Flutter BLoC Task Studio',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          BlocBuilder<TaskBloc, TaskState>(
            buildWhen: (prev, curr) => prev.canUndo != curr.canUndo,
            builder: (context, state) {
              return IconButton(
                key: const Key('undo_button'),
                tooltip: 'Undo last change',
                onPressed: state.canUndo
                    ? () => context
                        .read<TaskBloc>()
                        .add(const TaskUndoRequested())
                    : null,
                icon: const Icon(Icons.undo_rounded),
              );
            },
          ),
          BlocBuilder<TaskBloc, TaskState>(
            buildWhen: (prev, curr) =>
                prev.completedCount != curr.completedCount,
            builder: (context, state) {
              return TextButton.icon(
                key: const Key('clear_completed_button'),
                onPressed: state.completedCount > 0
                    ? () => context
                        .read<TaskBloc>()
                        .add(const TaskCompletedCleared())
                    : null,
                icon: const Icon(Icons.cleaning_services_rounded, size: 18),
                label: const Text('Clear Done'),
              );
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: BlocListener<TaskBloc, TaskState>(
        listenWhen: (prev, curr) => prev.lastAction != curr.lastAction,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.lastAction),
                duration: const Duration(milliseconds: 1400),
                behavior: SnackBarBehavior.floating,
              ),
            );
        },
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: BlocBuilder<TaskBloc, TaskState>(
                builder: (context, state) {
                  final tasks = state.filteredTasks;
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 820;
                      final mainColumn = Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _StatsStrip(state: state),
                          const SizedBox(height: 16),
                          _ComposerCard(
                            controller: _controller,
                            selectedPriority: _selectedPriority,
                            onPriorityChanged: (p) =>
                                setState(() => _selectedPriority = p),
                            onSubmit: _submitTask,
                            priorityColor: _priorityColor,
                          ),
                          const SizedBox(height: 16),
                          _FilterBar(
                            activeFilter: state.filter,
                            totalCount: state.tasks.length,
                            activeCount: state.activeCount,
                            completedCount: state.completedCount,
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: tasks.isEmpty
                                ? Center(
                                    child: Text(
                                      'No tasks match "${state.filter.name}".',
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(color: Colors.white60),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: tasks.length,
                                    separatorBuilder: (context, index) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (context, index) {
                                      final item = tasks[index];
                                      return _TaskCard(
                                        task: item,
                                        badgeColor:
                                            _priorityColor(item.priority),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );

                      if (!wide) {
                        return mainColumn;
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 7, child: mainColumn),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 4,
                            child: _BlocObserverPanel(state: state),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.state});

  final TaskState state;

  @override
  Widget build(BuildContext context) {
    final pct = (state.completionRate * 100).round();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _MetricPill(
                  label: 'Total',
                  value: '${state.tasks.length}',
                  color: const Color(0xFF818CF8),
                ),
                const SizedBox(width: 12),
                _MetricPill(
                  label: 'Active',
                  value: '${state.activeCount}',
                  color: const Color(0xFF38BDF8),
                ),
                const SizedBox(width: 12),
                _MetricPill(
                  label: 'Done',
                  value: '${state.completedCount}',
                  color: const Color(0xFF34D399),
                ),
                const Spacer(),
                Text(
                  '$pct% complete',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF34D399),
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: state.completionRate,
                minHeight: 8,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF6366F1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _ComposerCard extends StatelessWidget {
  const _ComposerCard({
    required this.controller,
    required this.selectedPriority,
    required this.onPriorityChanged,
    required this.onSubmit,
    required this.priorityColor,
  });

  final TextEditingController controller;
  final TaskPriority selectedPriority;
  final ValueChanged<TaskPriority> onPriorityChanged;
  final VoidCallback onSubmit;
  final Color Function(TaskPriority) priorityColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('task_input'),
                    controller: controller,
                    onSubmitted: (_) => onSubmit(),
                    decoration: const InputDecoration(
                      hintText: 'Add a Flutter BLoC task...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  key: const Key('add_task_button'),
                  onPressed: onSubmit,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Priority:', style: TextStyle(color: Colors.white70)),
                const SizedBox(width: 10),
                for (final p in TaskPriority.values) ...[
                  ChoiceChip(
                    label: Text(p.name.toUpperCase()),
                    selected: selectedPriority == p,
                    selectedColor: priorityColor(p).withValues(alpha: 0.28),
                    onSelected: (_) => onPriorityChanged(p),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.activeFilter,
    required this.totalCount,
    required this.activeCount,
    required this.completedCount,
  });

  final TaskFilter activeFilter;
  final int totalCount;
  final int activeCount;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<TaskFilter>(
      key: const Key('filter_bar'),
      segments: [
        ButtonSegment<TaskFilter>(
          value: TaskFilter.all,
          label: Text('All ($totalCount)'),
        ),
        ButtonSegment<TaskFilter>(
          value: TaskFilter.active,
          label: Text('Active ($activeCount)'),
        ),
        ButtonSegment<TaskFilter>(
          value: TaskFilter.completed,
          label: Text('Done ($completedCount)'),
        ),
      ],
      selected: <TaskFilter>{activeFilter},
      onSelectionChanged: (selection) {
        context.read<TaskBloc>().add(TaskFilterChanged(selection.first));
      },
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.badgeColor,
  });

  final TaskItem task;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Checkbox(
          key: Key('toggle_${task.id}'),
          value: task.isCompleted,
          onChanged: (_) =>
              context.read<TaskBloc>().add(TaskToggled(task.id)),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            color: task.isCompleted ? Colors.white54 : Colors.white,
          ),
        ),
        subtitle: Text(
          'ID: ${task.id}',
          style: const TextStyle(fontSize: 12, color: Colors.white38),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: badgeColor.withValues(alpha: 0.5)),
              ),
              child: Text(
                task.priority.name.toUpperCase(),
                style: TextStyle(
                  color: badgeColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              key: Key('delete_${task.id}'),
              tooltip: 'Delete task',
              onPressed: () =>
                  context.read<TaskBloc>().add(TaskDeleted(task.id)),
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlocObserverPanel extends StatelessWidget {
  const _BlocObserverPanel({required this.state});

  final TaskState state;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.monitor_heart_rounded, color: Color(0xFF34D399)),
                SizedBox(width: 8),
                Text(
                  'BLoC Inspector',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Filter: ${state.filter.name}\n'
                'History depth: ${state.history.length}\n'
                'Last action: ${state.lastAction}',
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Recent Transitions',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ValueListenableBuilder<List<String>>(
                valueListenable: AppBlocObserver.instance.transitions,
                builder: (context, logs, _) {
                  if (logs.isEmpty) {
                    return const Text(
                      'Dispatch an event to inspect transitions.',
                      style: TextStyle(color: Colors.white38, fontSize: 12),
                    );
                  }
                  return ListView.separated(
                    itemCount: logs.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 12),
                    itemBuilder: (context, i) {
                      return Text(
                        logs[i],
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: Color(0xFFA5B4FC),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
