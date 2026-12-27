import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:u2flutter_player/u2flutter_player.dart';

import 'ui/pages/route_not_found_page.dart';
import 'ui/routes.dart';
import 'ui/theme.dart';
import 'ui/tv/tv.dart';
import 'ui/utils/toast.dart';

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  final tv = args.contains('tv') || const bool.fromEnvironment('TV_MODE');
  if (tv) {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  runApp(tv ? const TvScope(child: U2App()) : const U2App());
}

class U2App extends StatelessWidget {
  const U2App({super.key});

  @override
  Widget build(BuildContext context) {
    final tv = TvScope.of(context);
    return MaterialApp(
      title: 'U2Flutter',
      theme: buildTheme(Brightness.light),
      darkTheme: tv ? tvTheme() : buildTheme(Brightness.dark),
      themeMode: tv ? ThemeMode.dark : ThemeMode.system,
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
