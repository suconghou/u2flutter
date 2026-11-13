import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../utils/data_helper.dart';
import '../widgets/video_grid.dart';
import '../widgets/async_body.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) => addQueryHistory(q));
  }

  @override
  Widget buildResults(BuildContext context) {
    if (query.isEmpty) return const SizedBox.shrink();
    _remember(query);
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: ResultPage(query, key: ValueKey(query)),
      ),
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return SuggestionPage(query, (q) {
      query = q;
      showResults(context);
    }, (q) => query = q);
  }
}

class SuggestionPage extends StatefulWidget {
  const SuggestionPage(
    this.query,
    this.onShowResult,
    this.onQuery, {
    super.key,
  });

  final String query;
  final ValueChanged<String> onShowResult;
  final ValueChanged<String> onQuery;

  @override
  State<SuggestionPage> createState() => _SuggestionPageState();
}

class _SuggestionPageState extends State<SuggestionPage> {
  late Future<Set<String>> _future = getQueryHistory();

  @override
  Widget build(BuildContext context) {
    return AsyncBody<Set<String>>(
      future: _future,
      onRetry: () => setState(() => _future = getQueryHistory()),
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
                  await delQueryHistory(item);
                  widget.onQuery(widget.query);
                  if (mounted) setState(() => _future = getQueryHistory());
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
  Future<dynamic> fetchPage(String pageToken) =>
      api.search(q: widget.query, pageToken: pageToken);

  @override
  Widget build(BuildContext context) {
    return AsyncBody(
      future: firstLoad,
      onRetry: () => setState(() => firstLoad = refresh()),
      builder: (_) => pagedBuilder(
        itemBuilder: (context, item) => buildSingleVideoItem(context, item),
      ),
    );
  }
}
