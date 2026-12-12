import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bloc_app/bloc/app_bloc_observer.dart';
import 'package:flutter_bloc_app/bloc/enterprise_bloc.dart';
import 'package:flutter_bloc_app/bloc/enterprise_event.dart';
import 'package:flutter_bloc_app/bloc/enterprise_state.dart';
import 'package:flutter_bloc_app/bloc/task_bloc.dart';
import 'package:flutter_bloc_app/bloc/task_event.dart';
import 'package:flutter_bloc_app/ui/enterprise_hub_page.dart';
import 'package:flutter_bloc_app/ui/task_board_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Bloc.observer = AppBlocObserver.instance;
  runApp(const TaskBoardApp());
}

class TaskBoardApp extends StatelessWidget {
  const TaskBoardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TaskBloc>(
          create: (_) => TaskBloc()..add(const TaskStarted()),
        ),
        BlocProvider<EnterpriseBloc>(
          create: (_) => EnterpriseBloc()..add(const EnterpriseStarted()),
        ),
      ],
      child: MaterialApp(
        title: 'Flutter BLoC Enterprise Studio',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6366F1),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF0F172A),
          cardTheme: const CardThemeData(
            color: Color(0xFF1E293B),
            elevation: 0,
          ),
        ),
        home: const AppShellPage(),
      ),
    );
  }
}

class AppShellPage extends StatefulWidget {
  const AppShellPage({super.key});

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          TaskBoardPage(),
          OfflinePushTab(),
          EkycComplianceTab(),
        ],
      ),
      bottomNavigationBar: BlocBuilder<EnterpriseBloc, EnterpriseState>(
        builder: (context, state) {
          return NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) =>
                setState(() => _selectedIndex = idx),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.checklist_rounded),
                label: 'Tasks',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible:
                      state.unreadNotifications > 0 ||
                      state.pendingOutbox.isNotEmpty,
                  label: Text(
                    '${state.unreadNotifications + state.pendingOutbox.length}',
                  ),
                  child: Icon(
                    state.isOnline
                        ? Icons.notifications_active_outlined
                        : Icons.cloud_off_rounded,
                  ),
                ),
                label: 'Offline & Push',
              ),
              const NavigationDestination(
                icon: Icon(Icons.verified_user_outlined),
                label: 'eKYC & Compliance',
              ),
            ],
          );
        },
      ),
    );
  }
}
