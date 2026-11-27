import 'dart:convert';

import 'package:boorusphere/data/repository/tags_blocker/entity/booru_tag.dart';
import 'package:boorusphere/domain/repository/tags_blocker_repo.dart';
import 'package:boorusphere/presentation/provider/data_backup/data_backup.dart';
import 'package:hive_ce/hive_ce.dart';

class BooruTagsBlockerRepo implements TagsBlockerRepo {
  BooruTagsBlockerRepo(this.box);

  final Box<BooruTag> box;

  @override
  Map<int, BooruTag> get() {
    return Map.from(box.toMap());
  }

  @override
  Future<void> delete(key) async {
    await box.delete(key);
  }

  @override
  Future<void> push(BooruTag value) async {
    final name = value.name.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    final tag = value.copyWith(name: name);
    if (tag.name.isNotEmpty && !box.values.contains(tag)) {
      await box.add(tag);
    }
  }

  @override
  Future<void> import(String src) async {
    final List maps = jsonDecode(src);
    if (maps.isEmpty) return;
    await box.deleteAll(box.keys);
    for (final data in maps) {
      if (data is Map) {
        final tag = BooruTag.fromJson(Map.from(data));
        await push(tag);
      } else if (data is String) {
        await push(BooruTag(name: data));
      }
    }
  }

  @override
  Future<BackupItem> export() async {
    return BackupItem(boxKey, box.values.map((e) => e.toJson()).toList());
  }

  static const String boxKey = 'blockedTags';

  /// Blocked out of the box. They show up as ordinary rules in the Tags
  /// Blocker page, where each one can be removed by hand afterwards.
  static const defaultTags = {
    'yaoi',
    'gay',
    'gay_male',
    'gay_sex',
    'gay_couple',
    'bara',
    'male/male',
    'male_on_male',
    'malexmale',
    'male_x_male',
    'boys_love',
    'shounen_ai',
    'shonen_ai',
    'shounen-ai',
    'boy_love',
    'gay_kiss',
    'gay_porn',
    'gay_anal',
    'bara_(genre)',
    'yaoi_(genre)',
  };

  static const _seededKey = 'blocked_defaults_seeded';

  /// Add [defaultTags] once per install; the flag keeps tags the user
  /// deleted from coming back on the next launch.
  static Future<void> seedDefaults(Box appState) async {
    if (appState.get(_seededKey, defaultValue: false) == true) return;
    final repo = BooruTagsBlockerRepo(Hive.box<BooruTag>(boxKey));
    for (final tag in defaultTags) {
      await repo.push(BooruTag(name: tag));
    }
    await appState.put(_seededKey, true);
  }

  static Future<void> prepare() async {
    final box = await Hive.openBox(boxKey);
    for (final tag in box.toMap().entries) {
      if (tag.value is String) {
        await box.put(tag.key, BooruTag(name: tag.value));
      }
    }
    await box.close();
    await Hive.openBox<BooruTag>(boxKey);
  }
}
