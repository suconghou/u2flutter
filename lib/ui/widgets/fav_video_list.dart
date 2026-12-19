import 'package:material_ui/material_ui.dart';

import '../../api/index.dart';
import '../../utils/data_helper.dart';
import 'favorite_list.dart';
import 'video_grid.dart';

class FavVideoList extends StatelessWidget {
  const FavVideoList({super.key});

  @override
  Widget build(BuildContext context) => FavoriteList(
    ids: getFavVIds,
    fetch: api.videoInfo,
    remove: delFavVIds,
    itemBuilder: buildSingleVideoItem,
    padding: const EdgeInsets.only(top: 10),
  );
}
