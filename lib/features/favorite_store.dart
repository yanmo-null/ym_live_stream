import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:hive/hive.dart';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'package:ym_live_stream/core/app_paths.dart';
import 'package:ym_live_stream/contract/live_models.dart';








class FavoriteRoom {
  
  final String roomId;

  
  
  final String? fakeRoomId;

  final String roomName;
  final String ownerName;
  final String ownerProfileUrl;
  final LIVE_SITE_E site;

  
  
  
  
  
  final String? uid;

  
  
  
  
  final bool specialFollowed;

  const FavoriteRoom({
    required this.roomId,
    required this.ownerName,
    required this.roomName,
    required this.ownerProfileUrl,
    required this.site,
    this.fakeRoomId,
    this.uid,
    this.specialFollowed = false,
  });

  
  String get key => '${site.name}_$roomId';

  
  FavoriteRoom copyWith({bool? specialFollowed}) => FavoriteRoom(
        roomId: roomId,
        fakeRoomId: fakeRoomId,
        uid: uid,
        roomName: roomName,
        ownerName: ownerName,
        ownerProfileUrl: ownerProfileUrl,
        site: site,
        specialFollowed: specialFollowed ?? this.specialFollowed,
      );

  
  
  
  
  FavoriteRoom? copyWithMeta({String? roomName, String? ownerName, String? ownerProfileUrl, String? uid}) {
    final nextRoomName = (roomName != null && roomName.isNotEmpty) ? roomName : this.roomName;
    final nextOwnerName = (ownerName != null && ownerName.isNotEmpty) ? ownerName : this.ownerName;
    final nextProfile = (ownerProfileUrl != null && ownerProfileUrl.isNotEmpty) ? ownerProfileUrl : this.ownerProfileUrl;
    final nextUid = (uid != null && uid.isNotEmpty) ? uid : this.uid;

    
    if (nextRoomName == this.roomName && nextOwnerName == this.ownerName && nextProfile == this.ownerProfileUrl && nextUid == this.uid) {
      return null;
    }

    return FavoriteRoom(
      roomId: roomId,
      fakeRoomId: fakeRoomId,
      uid: nextUid,
      roomName: nextRoomName,
      ownerName: nextOwnerName,
      ownerProfileUrl: nextProfile,
      site: site,
      specialFollowed: specialFollowed,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'room_id': roomId,
        'fake_room_id': fakeRoomId,
        'uid': uid,
        'room_name': roomName,
        'owner_name': ownerName,
        'owner_profile_url': ownerProfileUrl,
        'live_site': site.name,
        'special_followed': specialFollowed,
      };

  static FavoriteRoom? fromMap(Object? raw) {
    if (raw is! Map) return null;

    
    
    final rawId = raw['room_id'];
    final roomId = rawId?.toString().trim();
    if (roomId == null || roomId.isEmpty) return null; 

    final siteName = raw['live_site'];
    final site = LIVE_SITE_E.values.firstWhere(
      (e) => e.name == siteName,
      orElse: () => LIVE_SITE_E.LIVE_SITE_DOUYU,
    );

    final rawFake = raw['fake_room_id']?.toString().trim();
    final rawUid = raw['uid']?.toString().trim();

    return FavoriteRoom(
      roomId: roomId,
      fakeRoomId: (rawFake != null && rawFake.isNotEmpty) ? rawFake : null,
      uid: (rawUid != null && rawUid.isNotEmpty) ? rawUid : null,
      roomName: (raw['room_name'] as String?) ?? '',
      ownerName: (raw['owner_name'] as String?) ?? '',
      ownerProfileUrl: (raw['owner_profile_url'] as String?) ?? '',
      site: site,
      
      specialFollowed: raw['special_followed'] == true,
    );
  }
}













class FavoriteStore {
  static const String boxName = 'ym_favorites';

  
  
  static final FavoriteStore instance = FavoriteStore._();

  FavoriteStore._();

  Box<dynamic>? _box;

  
  final Map<dynamic, dynamic> _memory = {};

  
  bool get isMemoryMode => _box == null;

  
  
  
  
  Future<void> init() async {
    if (_box != null) return;

    try {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        
        final dir = await AppPaths.hiveDirectory();
        await _ensureWritable(dir);

        Hive.init(dir.path);
      } else {
        
        await Hive.initFlutter();
      }

      _box = await Hive.openBox<dynamic>(boxName);
    } catch (e) {
      
      
      debugPrint('[FavoriteStore] 磁盘不可用，收藏改为内存模式（重启后丢失）: $e');
      _box = null;
    }
  }

  
  
  
  
  Future<void> _ensureWritable(Directory dir) async {
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final probe = File('${dir.path}${Platform.pathSeparator}.write_probe');
    await probe.writeAsString('ok');
    await probe.delete();
  }

  
  dynamic _read(dynamic key) => _box?.get(key) ?? _memory[key];

  
  Future<void> _write(dynamic key, dynamic value) async {
    final box = _box;
    if (box != null) {
      await box.put(key, value);
    } else {
      _memory[key] = value;
    }
  }

  
  Future<void> _delete(dynamic key) async {
    final box = _box;
    if (box != null) {
      await box.delete(key);
    } else {
      _memory.remove(key);
    }
  }

  
  Iterable<dynamic> get _keys => _box?.keys ?? _memory.keys;

  
  bool _hasKey(dynamic key) => _box?.containsKey(key) ?? _memory.containsKey(key);

  
  List<FavoriteRoom> all() {
    final result = <FavoriteRoom>[];
    for (final key in _keys) {
      final room = FavoriteRoom.fromMap(_read(key));
      if (room != null) result.add(room);
    }
    return result;
  }

  
  List<FavoriteRoom> specialFollowed() => all().where((r) => r.specialFollowed).toList();

  
  FavoriteRoom? get(LIVE_SITE_E site, String roomId) {
    if (roomId.trim().isEmpty) return null;
    return FavoriteRoom.fromMap(_read('${site.name}_${roomId.trim()}'));
  }

  bool contains(LIVE_SITE_E site, String roomId) {
    if (roomId.trim().isEmpty) return false;
    return _hasKey('${site.name}_${roomId.trim()}');
  }

  
  bool isSpecialFollowed(LIVE_SITE_E site, String roomId) => get(site, roomId)?.specialFollowed ?? false;

  Future<void> add(FavoriteRoom room) async {
    await _write(room.key, room.toMap());
  }

  
  
  
  
  Future<void> setSpecialFollowed(LIVE_SITE_E site, String roomId, bool value) async {
    final existing = get(site, roomId);
    if (existing == null) return;
    if (existing.specialFollowed == value) return;
    await add(existing.copyWith(specialFollowed: value));
  }

  Future<void> remove(LIVE_SITE_E site, String roomId) async {
    await _delete('${site.name}_${roomId.trim()}');
  }

  
  
  
  
  
  
  
  
  

  
  String exportToJson() {
    final rooms = all().map((r) => r.toMap()).toList();
    return const JsonEncoder.withIndent('  ').convert(rooms);
  }

  
  
  
  
  
  Future<({int added, int updated, int skipped})> importFromJson(String text) async {
    final decoded = jsonDecode(text);
    if (decoded is! List) {
      throw const FormatException('导入文件的根节点必须是 JSON 数组');
    }

    var added = 0;
    var updated = 0;
    var skipped = 0;

    for (final raw in decoded) {
      final room = FavoriteRoom.fromMap(raw);
      if (room == null) {
        skipped++; 
        continue;
      }

      final exists = _hasKey(room.key);
      await _write(room.key, room.toMap());
      if (exists) {
        updated++;
      } else {
        added++;
      }
    }

    return (added: added, updated: updated, skipped: skipped);
  }
}
