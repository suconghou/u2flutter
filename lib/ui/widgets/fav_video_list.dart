import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../utils/favorites.dart';
import 'favorite_list.dart';
import 'video_grid.dart';

class FavVideoList extends StatelessWidget {
  const FavVideoList({super.key});

  @override
  Widget build(BuildContext context) => FavoriteList(
    favorites: Favorites.videos,
    fetch: api.videoInfo,
    itemBuilder: buildSingleVideoItem,
    padding: const EdgeInsets.only(top: 10),
  );
}
