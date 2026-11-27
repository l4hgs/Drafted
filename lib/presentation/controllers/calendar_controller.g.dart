// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$selectedDatePostsHash() => r'9f802cef5494eb286274552e90409d5a452357a5';

/// See also [selectedDatePosts].
@ProviderFor(selectedDatePosts)
final selectedDatePostsProvider = AutoDisposeProvider<List<Post>>.internal(
  selectedDatePosts,
  name: r'selectedDatePostsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$selectedDatePostsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef SelectedDatePostsRef = AutoDisposeProviderRef<List<Post>>;
String _$focusedMonthPostsHash() => r'48289934303a2df15a451f99cd0405331d2c0258';

/// See also [focusedMonthPosts].
@ProviderFor(focusedMonthPosts)
final focusedMonthPostsProvider = AutoDisposeProvider<List<Post>>.internal(
  focusedMonthPosts,
  name: r'focusedMonthPostsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$focusedMonthPostsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef FocusedMonthPostsRef = AutoDisposeProviderRef<List<Post>>;
String _$backlogPostsHash() => r'82a2dbff9db8817b350bf303270978bd38038afe';

/// See also [backlogPosts].
@ProviderFor(backlogPosts)
final backlogPostsProvider = AutoDisposeProvider<List<Post>>.internal(
  backlogPosts,
  name: r'backlogPostsProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$backlogPostsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef BacklogPostsRef = AutoDisposeProviderRef<List<Post>>;
String _$pipelineSummaryHash() => r'd87b75167e0bba9422bf56c4ac443edb1be6a56c';

/// See also [pipelineSummary].
@ProviderFor(pipelineSummary)
final pipelineSummaryProvider = AutoDisposeProvider<PipelineSummary>.internal(
  pipelineSummary,
  name: r'pipelineSummaryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$pipelineSummaryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef PipelineSummaryRef = AutoDisposeProviderRef<PipelineSummary>;
String _$calendarDayPlatformDotsHash() =>
    r'992eada98ba9514289916620e6548d715484abab';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

/// See also [calendarDayPlatformDots].
@ProviderFor(calendarDayPlatformDots)
const calendarDayPlatformDotsProvider = CalendarDayPlatformDotsFamily();

/// See also [calendarDayPlatformDots].
class CalendarDayPlatformDotsFamily extends Family<List<PlatformType>> {
  /// See also [calendarDayPlatformDots].
  const CalendarDayPlatformDotsFamily();

  /// See also [calendarDayPlatformDots].
  CalendarDayPlatformDotsProvider call(
    DateTime day,
  ) {
    return CalendarDayPlatformDotsProvider(
      day,
    );
  }

  @override
  CalendarDayPlatformDotsProvider getProviderOverride(
    covariant CalendarDayPlatformDotsProvider provider,
  ) {
    return call(
      provider.day,
    );
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'calendarDayPlatformDotsProvider';
}

/// See also [calendarDayPlatformDots].
class CalendarDayPlatformDotsProvider
    extends AutoDisposeProvider<List<PlatformType>> {
  /// See also [calendarDayPlatformDots].
  CalendarDayPlatformDotsProvider(
    DateTime day,
  ) : this._internal(
          (ref) => calendarDayPlatformDots(
            ref as CalendarDayPlatformDotsRef,
            day,
          ),
          from: calendarDayPlatformDotsProvider,
          name: r'calendarDayPlatformDotsProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$calendarDayPlatformDotsHash,
          dependencies: CalendarDayPlatformDotsFamily._dependencies,
          allTransitiveDependencies:
              CalendarDayPlatformDotsFamily._allTransitiveDependencies,
          day: day,
        );

  CalendarDayPlatformDotsProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.day,
  }) : super.internal();

  final DateTime day;

  @override
  Override overrideWith(
    List<PlatformType> Function(CalendarDayPlatformDotsRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: CalendarDayPlatformDotsProvider._internal(
        (ref) => create(ref as CalendarDayPlatformDotsRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        day: day,
      ),
    );
  }

  @override
  AutoDisposeProviderElement<List<PlatformType>> createElement() {
    return _CalendarDayPlatformDotsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is CalendarDayPlatformDotsProvider && other.day == day;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, day.hashCode);

    return _SystemHash.finish(hash);
  }
}

mixin CalendarDayPlatformDotsRef on AutoDisposeProviderRef<List<PlatformType>> {
  /// The parameter `day` of this provider.
  DateTime get day;
}

class _CalendarDayPlatformDotsProviderElement
    extends AutoDisposeProviderElement<List<PlatformType>>
    with CalendarDayPlatformDotsRef {
  _CalendarDayPlatformDotsProviderElement(super.provider);

  @override
  DateTime get day => (origin as CalendarDayPlatformDotsProvider).day;
}

String _$selectedDateHash() => r'5aba28d232e2deac1bfe9a83a7be1b92ef1dff0d';

/// See also [SelectedDate].
@ProviderFor(SelectedDate)
final selectedDateProvider =
    AutoDisposeNotifierProvider<SelectedDate, DateTime>.internal(
  SelectedDate.new,
  name: r'selectedDateProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$selectedDateHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$SelectedDate = AutoDisposeNotifier<DateTime>;
String _$focusedMonthHash() => r'077e6c351fa707790313eed79b59f987a337467b';

/// See also [FocusedMonth].
@ProviderFor(FocusedMonth)
final focusedMonthProvider =
    AutoDisposeNotifierProvider<FocusedMonth, DateTime>.internal(
  FocusedMonth.new,
  name: r'focusedMonthProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$focusedMonthHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$FocusedMonth = AutoDisposeNotifier<DateTime>;
String _$calendarViewModeNotifierHash() =>
    r'8b6f1a5652fb03df1720c9b9fa79b1b00930c025';

/// See also [CalendarViewModeNotifier].
@ProviderFor(CalendarViewModeNotifier)
final calendarViewModeNotifierProvider = AutoDisposeNotifierProvider<
    CalendarViewModeNotifier, CalendarViewMode>.internal(
  CalendarViewModeNotifier.new,
  name: r'calendarViewModeNotifierProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$calendarViewModeNotifierHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$CalendarViewModeNotifier = AutoDisposeNotifier<CalendarViewMode>;
String _$activeNavTabHash() => r'2370e51c769a4ad44580e84e528024b77e61bae7';

/// See also [ActiveNavTab].
@ProviderFor(ActiveNavTab)
final activeNavTabProvider =
    AutoDisposeNotifierProvider<ActiveNavTab, int>.internal(
  ActiveNavTab.new,
  name: r'activeNavTabProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$activeNavTabHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$ActiveNavTab = AutoDisposeNotifier<int>;
String _$activeChecklistPostIdHash() =>
    r'2fbdbfb3b48ab13dacca73ec0812c55635b63766';

/// See also [ActiveChecklistPostId].
@ProviderFor(ActiveChecklistPostId)
final activeChecklistPostIdProvider =
    AutoDisposeNotifierProvider<ActiveChecklistPostId, int>.internal(
  ActiveChecklistPostId.new,
  name: r'activeChecklistPostIdProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$activeChecklistPostIdHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$ActiveChecklistPostId = AutoDisposeNotifier<int>;

String _$activePublishPostIdHash() =>
    r'74ec91ab2345d0e9613049586731405961304958';

/// See also [ActivePublishPostId].
@ProviderFor(ActivePublishPostId)
final activePublishPostIdProvider =
    AutoDisposeNotifierProvider<ActivePublishPostId, int?>.internal(
  ActivePublishPostId.new,
  name: r'activePublishPostIdProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$activePublishPostIdHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$ActivePublishPostId = AutoDisposeNotifier<int?>;
String _$postsControllerHash() => r'0b8f9e8c757d2002036e4f426918cb0fa7e8ad0c';

/// See also [PostsController].
@ProviderFor(PostsController)
final postsControllerProvider =
    AutoDisposeNotifierProvider<PostsController, List<Post>>.internal(
  PostsController.new,
  name: r'postsControllerProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$postsControllerHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$PostsController = AutoDisposeNotifier<List<Post>>;

String _$radarControllerHash() => r'52ca93fe0123c9b8502938475620394850293847';

/// See also [RadarController].
@ProviderFor(RadarController)
final radarControllerProvider =
    AutoDisposeNotifierProvider<RadarController, List<RadarEvent>>.internal(
  RadarController.new,
  name: r'radarControllerProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$radarControllerHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$RadarController = AutoDisposeNotifier<List<RadarEvent>>;

String _$milestoneStickersControllerHash() =>
    r'85fd02bc3456e1f0724150697842516072415069';

/// See also [MilestoneStickersController].
@ProviderFor(MilestoneStickersController)
final milestoneStickersControllerProvider = AutoDisposeNotifierProvider<
    MilestoneStickersController, Map<String, MilestoneStickerType>>.internal(
  MilestoneStickersController.new,
  name: r'milestoneStickersControllerProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$milestoneStickersControllerHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$MilestoneStickersController
    = AutoDisposeNotifier<Map<String, MilestoneStickerType>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
