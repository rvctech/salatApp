import 'package:home_widget/home_widget.dart';

class HomeWidgetService {
  static const _widgetName = 'SalatTimesWidget';

  static Future<void> update({
    required String prayerName,
    required String prayerTime,
    required ({int h, int m, int s}) countdown,
  }) async {
    try {
      await HomeWidget.saveWidgetData<String>('prayer_name', prayerName);
      await HomeWidget.saveWidgetData<String>('prayer_time', prayerTime);

      final cd = countdown;
      final cdText =
          '${cd.h.toString().padLeft(2, '0')}:${cd.m.toString().padLeft(2, '0')}:${cd.s.toString().padLeft(2, '0')}';
      await HomeWidget.saveWidgetData<String>('countdown', cdText);

      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: _widgetName,
      );
    } catch (_) {
      // Widget not on home screen — silently ignore
    }
  }
}
