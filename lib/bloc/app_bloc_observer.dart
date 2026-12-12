import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppBlocObserver extends BlocObserver {
  AppBlocObserver._();

  static final AppBlocObserver instance = AppBlocObserver._();

  final ValueNotifier<List<String>> transitions = ValueNotifier<List<String>>(
    const <String>[],
  );

  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    debugPrint('[BLoC Event] ${bloc.runtimeType} -> $event');
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    super.onTransition(bloc, transition);
    final entry =
        '${transition.event.runtimeType} -> ${transition.nextState}';
    debugPrint('[BLoC Transition] $entry');
    transitions.value = <String>[entry, ...transitions.value.take(11)];
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    debugPrint('[BLoC Error] ${bloc.runtimeType}: $error');
    super.onError(bloc, error, stackTrace);
  }
}
