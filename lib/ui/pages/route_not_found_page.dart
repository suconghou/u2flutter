import 'package:material_ui/material_ui.dart';

class RouteNotFoundPage extends StatelessWidget {
  const RouteNotFoundPage({super.key, required this.page});
  final String? page;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('404: $page')));
  }
}
