import 'package:material_ui/material_ui.dart';
import 'package:u2flutter_player/u2flutter_player.dart';

import 'ui/pages/route_not_found_page.dart';
import 'ui/routes.dart';
import 'ui/theme.dart';
import 'ui/utils/toast.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const U2App());
}

class U2App extends StatelessWidget {
  const U2App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'U2Flutter',
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      navigatorKey: navigatorKey,
      navigatorObservers: [playerRouteObserver],
      builder: (context, child) {
        return Overlay(
          key: toastOverlayKey,
          initialEntries: [
            OverlayEntry(
              maintainState: true,
              opaque: true,
              builder: (_) => child ?? const SizedBox.shrink(),
            ),
          ],
        );
      },
      routes: routes,
      onUnknownRoute: (settings) => MaterialPageRoute(
        builder: (_) => RouteNotFoundPage(page: settings.name),
      ),
    );
  }
}
