import 'package:aurora_tun_desktop/core/native/native_window.dart';
import 'package:aurora_tun_desktop/features/bootstrap/bootstrap_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  NativeWindow.initialize();
  runApp(const ProviderScope(child: AppBootstrap()));
}
