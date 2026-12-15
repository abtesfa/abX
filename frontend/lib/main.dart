
import 'package:flutter/material.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep main() limited to binding setup and rendering. Startup services are
  // launched by SplashScreen after the first frame has been rendered.
  runApp(const AbxApp());
}
