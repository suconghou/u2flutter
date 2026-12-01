import 'package:material_ui/material_ui.dart';

const _placeholder = 'images/loading.gif';
const _errorAsset = 'images/error.jpg';

Widget imgShow(String cover, String cover2) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final maxWidth = constraints.maxWidth;
      final bounded = maxWidth.isFinite;
      final logical = bounded ? maxWidth : 480.0;
      final cache = logical.clamp(48, 720).round();
      final width = bounded ? maxWidth : null;
      return _cover(
        cover,
        cache: cache,
        width: width,
        onError: (_, _, _) => _cover(
          cover2,
          cache: cache,
          width: width,
          onError: (_, _, _) => Image.asset(
            _errorAsset,
            fit: BoxFit.cover,
            width: width,
            cacheWidth: cache,
            useLogicalCacheSize: true,
          ),
        ),
      );
    },
  );
}

Widget _cover(
  String url, {
  required int cache,
  required double? width,
  required ImageErrorWidgetBuilder onError,
}) {
  if (!url.startsWith('http')) {
    return Image.asset(
      url,
      fit: BoxFit.cover,
      width: width,
      cacheWidth: cache,
      useLogicalCacheSize: true,
    );
  }
  return FadeInImage.assetNetwork(
    image: url,
    placeholder: _placeholder,
    width: width,
    fit: BoxFit.cover,
    fadeInDuration: const Duration(milliseconds: 200),
    transition: FadeInImageTransition.fadeInOver,
    imageCacheWidth: cache,
    placeholderCacheWidth: cache,
    useLogicalCacheSize: true,
    imageErrorBuilder: onError,
    placeholderErrorBuilder: onError,
  );
}
