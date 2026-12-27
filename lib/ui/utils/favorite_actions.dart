import '../../utils/favorites.dart';
import 'toast.dart';

Future<FavoriteStatus?> readFavoriteStatus(String video, String channel) async {
  try {
    return await favoriteStatus(video, channel);
  } catch (_) {
    return null;
  }
}

Future<void> toggleFavorite(
  Favorites collection,
  String id,
  bool wasSaved,
) async {
  try {
    await collection.setSaved(id, !wasSaved);
    final channel = collection == Favorites.channels;
    toast(
      channel
          ? (wasSaved ? '已取消收藏此频道' : '已收藏此频道')
          : (wasSaved ? '已取消收藏' : '已加入收藏'),
    );
  } catch (_) {
    toast('更新收藏失败');
  }
}
