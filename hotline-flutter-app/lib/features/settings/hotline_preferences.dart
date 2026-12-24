import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Local display and calling preferences shared by Settings and Callbacks.
/// Nothing here is sent off the device.
class HotlinePreferences {
  const HotlinePreferences({
    this.callbackReminders = true,
    this.overdueIndicators = true,
    this.compactLists = false,
    this.showPhoneNumbers = true,
    this.defaultQueueId,
    this.nextCallDelay = const Duration(seconds: 10),
  });

  final bool callbackReminders;
  final bool overdueIndicators;
  final bool compactLists;
  final bool showPhoneNumbers;
  final String? defaultQueueId;
  final Duration nextCallDelay;

  HotlinePreferences copyWith({
    bool? callbackReminders,
    bool? overdueIndicators,
    bool? compactLists,
    bool? showPhoneNumbers,
    String? defaultQueueId,
    bool clearQueue = false,
    Duration? nextCallDelay,
  }) {
    return HotlinePreferences(
      callbackReminders: callbackReminders ?? this.callbackReminders,
      overdueIndicators: overdueIndicators ?? this.overdueIndicators,
      compactLists: compactLists ?? this.compactLists,
      showPhoneNumbers: showPhoneNumbers ?? this.showPhoneNumbers,
      defaultQueueId: clearQueue
          ? null
          : (defaultQueueId ?? this.defaultQueueId),
      nextCallDelay: nextCallDelay ?? this.nextCallDelay,
    );
  }
}

final hotlinePreferencesProvider =
    NotifierProvider<HotlinePreferencesController, HotlinePreferences>(
      HotlinePreferencesController.new,
    );

class HotlinePreferencesController extends Notifier<HotlinePreferences> {
  @override
  HotlinePreferences build() => const HotlinePreferences();

  void setCallbackReminders(bool value) {
    state = state.copyWith(callbackReminders: value);
  }

  void setOverdueIndicators(bool value) {
    state = state.copyWith(overdueIndicators: value);
  }

  void setCompactLists(bool value) {
    state = state.copyWith(compactLists: value);
  }

  void setShowPhoneNumbers(bool value) {
    state = state.copyWith(showPhoneNumbers: value);
  }

  void setDefaultQueue(String? id) {
    state = state.copyWith(defaultQueueId: id, clearQueue: id == null);
  }

  void setNextCallDelay(Duration delay) {
    const allowed = <Duration>[
      Duration(seconds: 5),
      Duration(seconds: 10),
      Duration(seconds: 15),
      Duration(seconds: 30),
    ];
    if (!allowed.contains(delay)) return;
    state = state.copyWith(nextCallDelay: delay);
  }

  void reset() => state = const HotlinePreferences();
}
