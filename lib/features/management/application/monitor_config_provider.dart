import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/monitor_config.dart';

final monitorConfigProvider = Provider<MonitorConfig>(
  (ref) => const MonitorConfig(),
);
