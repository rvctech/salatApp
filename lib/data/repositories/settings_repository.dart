import '../../core/utils/storage.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  Future<AppSettings> load() async {
    final data = await Storage.loadSettings();
    if (data == null) return const AppSettings();
    return AppSettings.fromJson(data);
  }

  Future<void> save(AppSettings settings) =>
      Storage.saveSettings(settings.toJson());
}
