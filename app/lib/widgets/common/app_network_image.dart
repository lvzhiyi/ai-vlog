import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import 'package:ai_vlog_app/media/diary_media.dart';

class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    required this.fallback,
    this.fit = BoxFit.cover,
  });
  final String url;
  final Widget fallback;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    final resolved = resolveApiUrl(url);
    if (resolved == null) return fallback;
    return CachedNetworkImage(
      imageUrl: resolved,
      fit: fit,
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
  }
}
