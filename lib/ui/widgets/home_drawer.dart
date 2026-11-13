import 'package:material_ui/material_ui.dart';

class HomeDrawer extends StatelessWidget {
  const HomeDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final screen = MediaQuery.sizeOf(context).width;
    final raw = screen * 0.68;
    final drawerWidth = raw < 220 ? 220.0 : (raw > 260 ? 260.0 : raw);

    Widget tile(IconData icon, String title, String route) {
      return ListTile(
        leading: Icon(icon, color: primary),
        title: Text(title),
        onTap: () {
          final nav = Navigator.of(context);
          nav.pop();
          nav.pushNamed(route);
        },
      );
    }

    return Drawer(
      width: drawerWidth,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () {
                final nav = Navigator.of(context);
                nav.pop();
                nav.pushNamed('/player');
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
                child: Column(
                  children: [
                    ClipOval(
                      child: Image.network(
                        'https://assets.suconghou.cn/u2web/static/dist/favicon.ico',
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        cacheWidth: 64,
                        cacheHeight: 64,
                        useLogicalCacheSize: true,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.play_circle_fill,
                          size: 64,
                          color: primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'U2FLUTTER',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: [
                  tile(Icons.favorite, '我的收藏', '/favorites'),
                  tile(Icons.cast, '投屏助手', '/share'),
                  tile(Icons.settings, '系统设置', '/settings'),
                  tile(Icons.info, '关于应用', '/about'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
