import 'package:material_ui/material_ui.dart';

import '../utils/toast.dart';

class AsyncBody<T> extends StatefulWidget {
  const AsyncBody({
    super.key,
    required this.future,
    required this.builder,
    this.onRetry,
  });

  final Future<T> future;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;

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
            child: TextButton(
              onPressed: widget.onRetry ?? () => toast('${snapshot.error}'),
              child: const Text('加载失败，点击重试'),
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
  Widget build(BuildContext context) => Center(child: Text(text));
}
