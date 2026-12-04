import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/core/logging/domain/enums/log_level_enum.dart';

class LogFilterState {
  const LogFilterState({
    this.searchQuery = '',
    this.selectedLevel,
    this.showOnlyErrors = false,
  });

  final String searchQuery;
  final LogLevelEnum? selectedLevel;
  final bool showOnlyErrors;

  LogFilterState copyWith({
    String? searchQuery,
    LogLevelEnum? selectedLevel,
    bool clearSelectedLevel = false,
    bool? showOnlyErrors,
  }) {
    return LogFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedLevel: clearSelectedLevel
          ? null
          : selectedLevel ?? this.selectedLevel,
      showOnlyErrors: showOnlyErrors ?? this.showOnlyErrors,
    );
  }
}

class LogFilterNotifier extends Notifier<LogFilterState> {
  @override
  LogFilterState build() => const LogFilterState();

  void updateSearch(String value) {
    state = state.copyWith(searchQuery: value);
  }

  void updateLevel(LogLevelEnum? level) {
    state = state.copyWith(
      selectedLevel: level,
      clearSelectedLevel: level == null,
    );
  }

  void toggleErrors(bool value) {
    state = state.copyWith(showOnlyErrors: value);
  }

  void clear() {
    state = const LogFilterState();
  }
}

final logFilterProvider = NotifierProvider<LogFilterNotifier, LogFilterState>(
  LogFilterNotifier.new,
);
