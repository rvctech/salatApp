import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A ticking timestamp that re-renders the widget tree every second.
final clockProvider = StreamProvider<int>((ref) {
  return Stream.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now().millisecondsSinceEpoch,
  );
});
