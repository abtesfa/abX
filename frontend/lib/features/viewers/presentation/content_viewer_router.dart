import 'package:flutter/material.dart';

import 'pdf_reader_screen.dart';
import 'photo_viewer_screen.dart';
import 'video_player_screen.dart';
import 'web_viewer_screen.dart';

/// Central entry point for opening saved content in the correct in-app viewer.
class ContentViewerRouter {
  ContentViewerRouter._();

  static Future<void> openItem(
    BuildContext context, {
    required String itemType,
    required Map<String, Object?> item,
    List<String>? photoPaths,
    int photoIndex = 0,
  }) async {
    if (itemType == 'bookmark') {
      await openLink(context,
          url: item['url']?.toString() ?? '',
          title: item['title']?.toString() ?? 'Saved link');
      return;
    }

    final path = item['path']?.toString() ?? '';
    if (path.isEmpty) return;
    final title = item['name']?.toString() ?? 'abX content';
    final category = item['category']?.toString().toLowerCase() ?? '';
    final mime = item['mime_type']?.toString().toLowerCase() ?? '';
    final lowerPath = path.toLowerCase();

    if (category == 'photo' || mime.startsWith('image/')) {
      await openPhoto(context, paths: photoPaths ?? [path], index: photoIndex, title: title);
    } else if (category == 'video' || mime.startsWith('video/')) {
      await openVideo(context, path: path, title: title);
    } else if (lowerPath.endsWith('.pdf') || mime == 'application/pdf') {
      await openPdf(context, path: path, title: title);
    }
  }

  static Future<void> openPdf(BuildContext context, {required String path, required String title}) {
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PdfReaderScreen(path: path, title: title),
    ));
  }

  static Future<void> openPhoto(
    BuildContext context, {
    required List<String> paths,
    required int index,
    String? title,
  }) {
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PhotoViewerScreen(paths: paths, initialIndex: index, title: title),
    ));
  }

  static Future<void> openVideo(BuildContext context, {required String path, required String title}) {
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AbxVideoPlayerScreen(path: path, title: title),
    ));
  }

  static Future<void> openLink(BuildContext context, {required String url, required String title}) {
    final value = url.trim();
    if (value.isEmpty) return Future<void>.value();
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => WebViewerScreen(url: value, title: title),
    ));
  }
}
