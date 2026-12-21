import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show ReorderableListView, ReorderableDelayedDragStartListener;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import '../../api/netease_social.dart';
import '../../api/netease_client.dart' show CatalogSearchType;
import '../../pages/../api/music_repository.dart';
import '../../pages/../api/netease_collection_service.dart';
import '../../pages/../design_system/design_system.dart';
import '../../pages/../services/download_service.dart';
import '../../pages/../domain/models.dart';
import '../../pages/../state/playback_state.dart';
import '../../pages/../state/settings_store.dart';
import '../../pages/page_utils.dart';
import '../../pages/setting/settings_pages.dart' show PrefBuilder;
import '../../pages/shell.dart';
import '../../pages/track_actions.dart';

part 'pages/shared.dart';
part 'pages/search_landing_page.dart';
part 'pages/search_result_page.dart';
part 'pages/playlist_category_page.dart';
part 'pages/library_category_page.dart';
part 'pages/playlist_page.dart';
part 'pages/album_page.dart';
part 'pages/artist_page.dart';
part 'pages/artist_info_page.dart';
part 'pages/artist_songs_page.dart';
part 'pages/artist_albums_page.dart';
part 'pages/everyday_page.dart';
part 'pages/history_page.dart';
part 'pages/comment_page.dart';
part 'pages/song_wiki_page.dart';
