import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/repositories/settings_repository.dart';

final _settingsRepoProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository();
});

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AsyncValue<AppSettings>>((ref) {
  return SettingsNotifier(ref.read(_settingsRepoProvider));
});

class SettingsNotifier extends StateNotifier<AsyncValue<AppSettings>> {
  final SettingsRepository _repo;

  SettingsNotifier(this._repo) : super(const AsyncLoading()) {
    _init();
  }

  Future<void> _init() async {
    final s = await _repo.load();
    state = AsyncData(s);
  }

  Future<void> update(AppSettings settings) async {
    await _repo.save(settings);
    state = AsyncData(settings);
  }
}
