import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../service/notification_service.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
