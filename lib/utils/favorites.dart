import 'package:flutter/foundation.dart';

import 'store.dart';

/// The two collections retain the existing preference keys. Notify open lists
/// only after a successful write, including changes made on another route.
class Favorites extends ChangeNotifier {
  Favorites._(this._key);

  static final videos = Favorites._(PrefKeys.favVideoIds);
  static final channels = Favorites._(PrefKeys.favChannelIds);

  final String _key;

  Future<Set<String>> ids() => Store.getSet(_key);

  Future<void> setSaved(String id, bool saved) async {
    if (id.isEmpty) return;
    await Store.updateSet(
      _key,
      (ids) => saved ? (ids..add(id)) : (ids..remove(id)),
    );
    notifyListeners();
  }
}

typedef FavoriteStatus = ({bool video, bool channel});

Future<FavoriteStatus> favoriteStatus(String videoId, String channelId) async {
  Future<bool> contains(Favorites collection, String id) async =>
      id.isNotEmpty && (await collection.ids()).contains(id);
  final (video, channel) = await (
    contains(Favorites.videos, videoId),
    contains(Favorites.channels, channelId),
  ).wait;
  return (video: video, channel: channel);
}
