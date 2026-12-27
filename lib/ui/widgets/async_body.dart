import 'package:material_ui/material_ui.dart';

import '../tv/tv.dart';
import '../utils/toast.dart';

class AsyncBody<T> extends StatefulWidget {
  const AsyncBody({
    super.key,
    required this.future,
    required this.builder,
    this.onRetry,
    this.showError = false,
  });

  final Future<T> future;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;
  final bool showError;

  @override
  State<AsyncBody<T>> createState() => _AsyncBodyState<T>();
}

class _AsyncBodyState<T> extends State<AsyncBody<T>> {
  T? _cache;
  Object? _toastedFor;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: widget.future,
      builder: (context, snapshot) {
        if (snapshot.hasData) _cache = snapshot.data as T;
        if (snapshot.connectionState != ConnectionState.done) {
          if (_cache != null) return widget.builder(_cache as T);
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError && _cache == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.showError)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                TextButton(
                  autofocus: TvScope.of(context),
                  onPressed: widget.onRetry ?? () => toast('${snapshot.error}'),
                  child: Text(widget.showError ? '重试' : '加载失败，点击重试'),
                ),
              ],
            ),
          );
        }
        if (snapshot.hasError && _cache != null) {
          if (!identical(_toastedFor, widget.future)) {
            _toastedFor = widget.future;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) toast('刷新失败');
            });
          }
          return widget.builder(_cache as T);
        }
        return widget.builder(snapshot.data as T);
      },
    );
  }
}

class EmptyTip extends StatelessWidget {
  const EmptyTip(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
