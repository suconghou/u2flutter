import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../model/video.dart';
import '../../utils/data_helper.dart';
import '../tv/tv.dart';
import '../tv/video_grid.dart';
import '../utils/toast.dart';
import '../widgets/async_body.dart';
import '../widgets/video_grid.dart';
import 'paged_state.dart';

class SearchPageDelegate extends SearchDelegate<Map> {
  SearchPageDelegate()
    : super(
        searchFieldLabel: '输入关键词搜索',
        searchFieldStyle: const TextStyle(fontSize: 14),
      );

  String? _recordedQuery;

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          if (query.isEmpty) {
            close(context, {});
          } else {
            query = '';
            showSuggestions(context);
          }
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: AnimatedIcon(
        icon: AnimatedIcons.menu_arrow,
        progress: transitionAnimation,
      ),
      onPressed: () => close(context, {}),
    );
  }

  void _remember(String q) {
    if (_recordedQuery == q) return;
    _recordedQuery = q;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await addQueryHistory(q);
      } catch (_) {
        _recordedQuery = null;
        toast('搜索记录保存失败');
      }
    });
  }

  @override
  Widget buildResults(BuildContext context) {
    final term = query.trim();
    if (term.isEmpty) return const SizedBox.shrink();
    _remember(term);
    return ResultPage(term, key: ValueKey(term));
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return SuggestionPage(
      query,
      (q) {
        query = q;
        showResults(context);
      },
      (q) {
        if (_recordedQuery == q) _recordedQuery = null;
      },
    );
  }
}

class SuggestionPage extends StatefulWidget {
  const SuggestionPage(
    this.query,
    this.onShowResult,
    this.onRemoved, {
    super.key,
  });

  final String query;
  final ValueChanged<String> onShowResult;
  final ValueChanged<String> onRemoved;

  @override
  State<SuggestionPage> createState() => _SuggestionPageState();
}

class _SuggestionPageState extends State<SuggestionPage> {
  late Future<Set<String>> _future = getQueryHistory();

  @override
  Widget build(BuildContext context) {
    return AsyncBody<Set<String>>(
      future: _future,
      onRetry: () => setState(() {
        _future = getQueryHistory();
      }),
      builder: (suggestions) {
        final q = widget.query.trim().toLowerCase();
        final shown = [
          for (final item in suggestions)
            if (q.isEmpty || item.toLowerCase().contains(q)) item,
        ];
        if (shown.isEmpty) return const EmptyTip('无搜索记录');
        return ListView.builder(
          itemCount: shown.length,
          itemBuilder: (context, i) {
            final item = shown[i];
            return ListTile(
              onTap: () => widget.onShowResult(item),
              title: Text(item),
              trailing: IconButton(
                iconSize: 24,
                onPressed: () async {
                  try {
                    await delQueryHistory(item);
                  } catch (_) {
                    if (mounted) toast('搜索记录删除失败');
                    return;
                  }
                  if (!mounted) return;
                  widget.onRemoved(item);
                  setState(() {
                    _future = getQueryHistory();
                  });
                },
                icon: const Icon(Icons.close),
              ),
            );
          },
        );
      },
    );
  }
}

class ResultPage extends StatefulWidget {
  const ResultPage(this.query, {super.key});
  final String query;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> with PagedListMixin {
  @override
  Future<PageData> fetchPage(String pageToken, {required bool refresh}) =>
      api.search(q: widget.query, pageToken: pageToken, refresh: refresh);

  @override
  Widget build(BuildContext context) => pagedBody(
    emptyText: '无结果',
    sliverBuilder: (items) => TvScope.of(context)
        ? TvVideoGrid(items, autofocus: true)
        : SliverList.builder(
            itemCount: items.length,
            itemBuilder: (context, i) =>
                buildSingleVideoItem(context, items[i]),
          ),
  );
}
