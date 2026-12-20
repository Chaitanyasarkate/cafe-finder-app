import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/cafes/presentation/controllers/cafe_discovery_controller.dart';
import '../features/map/presentation/screens/cafe_map_screen.dart';

/// Root application widget wiring warm Material 3 Light & Dark themes
/// to the [CafeDiscoveryController].
class CafeFinderApp extends StatelessWidget {
  const CafeFinderApp({
    super.key,
    required this.controller,
    this.mapBuilder,
  });

  final CafeDiscoveryController controller;
  final Widget Function(BuildContext context)? mapBuilder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Cafe Finder',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.themeMode,
          home: CafeMapScreen(
            controller: controller,
            mapBuilder: mapBuilder,
          ),
        );
      },
    );
  }
}
