import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Current time source. Overridden in tests with a fixed clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Initial route used by GoRouter. Tests override this to start on a tab.
final initialRouteProvider = Provider<String>((ref) => '/splash');
