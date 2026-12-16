import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/game_role.dart';
import '../../models/player.dart';
import 'app_strings.dart';

/// Persisted summary of a completed match.
class MatchHistoryEntry {
  final int? id;
  final String roomName;
  final int roundsPlayed;
  final String winnerName;
  final int winnerScore;
  final DateTime playedAt;
  final List<Player> standings;

  const MatchHistoryEntry({
    this.id,
    required this.roomName,
    required this.roundsPlayed,
    required this.winnerName,
    required this.winnerScore,
    required this.playedAt,
    required this.standings,
  });

  Map<String, dynamic> toDbMap() => {
        'room_name': roomName,
        'rounds_played': roundsPlayed,
        'winner_name': winnerName,
        'winner_score': winnerScore,
        'played_at': playedAt.toIso8601String(),
        'standings_json': jsonEncode(standings.map((e) => e.toJson()).toList()),
      };

  factory MatchHistoryEntry.fromDbMap(Map<String, dynamic> map) {
    final rawList = jsonDecode(map['standings_json'] as String? ?? '[]')
        as List<dynamic>;
    return MatchHistoryEntry(
      id: map['id'] as int?,
      roomName: map['room_name'] as String? ?? 'Room',
      roundsPlayed: (map['rounds_played'] as num?)?.toInt() ?? 0,
      winnerName: map['winner_name'] as String? ?? '',
      winnerScore: (map['winner_score'] as num?)?.toInt() ?? 0,
      playedAt: DateTime.tryParse(map['played_at'] as String? ?? '') ??
          DateTime.now(),
      standings: rawList
          .map((e) => Player.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Offline SQLite + SharedPreferences persistence helper.
class LocalStorage {
  LocalStorage._();
  static final LocalStorage instance = LocalStorage._();

  static const _prefPlayerName = 'kp_player_name';
  static const _prefLanguage = 'kp_language';
  static const _prefSoundEnabled = 'kp_sound_enabled';

  Database? _db;

  Future<Database?> _database() async {
    if (_db != null) return _db;
    try {
      final dbDir = await getDatabasesPath();
      final dbPath = p.join(dbDir, 'kallanum_policum.db');
      _db = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE custom_roles (
              id TEXT PRIMARY KEY,
              name_en TEXT NOT NULL,
              name_ml TEXT NOT NULL,
              emoji TEXT NOT NULL,
              points INTEGER NOT NULL,
              is_enabled INTEGER NOT NULL,
              special_ability TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE match_history (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              room_name TEXT NOT NULL,
              rounds_played INTEGER NOT NULL,
              winner_name TEXT NOT NULL,
              winner_score INTEGER NOT NULL,
              played_at TEXT NOT NULL,
              standings_json TEXT NOT NULL
            )
          ''');
        },
      );
      return _db;
    } catch (_) {
      return null;
    }
  }

  Future<String> loadPlayerName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_prefPlayerName) ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> savePlayerName(String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefPlayerName, name.trim());
    } catch (_) {}
  }

  Future<AppLanguage> loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return AppLanguage.fromCode(prefs.getString(_prefLanguage));
    } catch (_) {
      return AppLanguage.ml;
    }
  }

  Future<void> saveLanguage(AppLanguage lang) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLanguage, lang.code);
    } catch (_) {}
  }

  Future<bool> loadSoundEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_prefSoundEnabled) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> saveSoundEnabled(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefSoundEnabled, value);
    } catch (_) {}
  }

  Future<List<GameRole>> loadCustomRoles() async {
    final db = await _database();
    if (db == null) return GameRole.presetCustomRoles();
    try {
      final rows = await db.query('custom_roles');
      if (rows.isEmpty) {
        return GameRole.presetCustomRoles();
      }
      return rows
          .map(
            (r) => GameRole(
              id: r['id'] as String,
              nameEn: r['name_en'] as String,
              nameMl: r['name_ml'] as String,
              emoji: r['emoji'] as String,
              points: (r['points'] as num).toInt(),
              isMandatory: false,
              isEnabled: (r['is_enabled'] as num).toInt() == 1,
              specialAbility: r['special_ability'] as String?,
            ),
          )
          .toList();
    } catch (_) {
      return GameRole.presetCustomRoles();
    }
  }

  Future<void> saveCustomRoles(List<GameRole> roles) async {
    final db = await _database();
    if (db == null) return;
    try {
      final customOnly = roles.where((r) => !r.isMandatory).toList();
      await db.transaction((txn) async {
        await txn.delete('custom_roles');
        for (final role in customOnly) {
          await txn.insert('custom_roles', {
            'id': role.id,
            'name_en': role.nameEn,
            'name_ml': role.nameMl,
            'emoji': role.emoji,
            'points': role.points,
            'is_enabled': role.isEnabled ? 1 : 0,
            'special_ability': role.specialAbility,
          });
        }
      });
    } catch (_) {}
  }

  Future<void> saveMatchHistory(MatchHistoryEntry entry) async {
    final db = await _database();
    if (db == null) return;
    try {
      await db.insert('match_history', entry.toDbMap());
    } catch (_) {}
  }

  Future<List<MatchHistoryEntry>> loadMatchHistory() async {
    final db = await _database();
    if (db == null) return const [];
    try {
      final rows = await db.query(
        'match_history',
        orderBy: 'id DESC',
        limit: 50,
      );
      return rows.map(MatchHistoryEntry.fromDbMap).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> clearMatchHistory() async {
    final db = await _database();
    if (db == null) return;
    try {
      await db.delete('match_history');
    } catch (_) {}
  }
}
