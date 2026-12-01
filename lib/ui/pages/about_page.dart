import 'package:material_ui/material_ui.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(title: const Text('关于应用')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 24, 16, 16 + bottom),
        children: [
          Center(
            child: Icon(
              Icons.play_circle_fill,
              size: 56,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'U2Flutter',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'U2WEB 的 Flutter 版',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          const _AboutTile(
            icon: Icons.public,
            title: '项目来源',
            body: 'https://github.com/suconghou/u2web',
          ),
          const _AboutTile(
            icon: Icons.code,
            title: '开源地址',
            body: 'https://github.com/suconghou/u2flutter',
          ),
          const _AboutTile(
            icon: Icons.info_outline,
            title: '说明',
            body: '本项目仅作为学习使用。如果你觉得有用，可以给仓库加一颗 Star。',
          ),
        ],
      ),
    );
  }
}

class _AboutTile extends StatelessWidget {
  const _AboutTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.primary),
        title: Text(title),
        subtitle: Text(body),
      ),
    );
  }
}
