import 'package:material_ui/material_ui.dart';

class LoadMoreFooter extends StatelessWidget {
  const LoadMoreFooter({
    super.key,
    required this.nomore,
    this.error = false,
    this.onRetry,
  });

  final bool nomore;
  final bool error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (error) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 20),
        child: Center(
          child: TextButton(onPressed: onRetry, child: const Text('加载失败，点击重试')),
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 20),
      child: Center(
        child: Text(
          nomore ? '没有更多数据' : '正在加载中...',
          style: TextStyle(
            color: nomore ? scheme.onSurfaceVariant : scheme.primary,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
