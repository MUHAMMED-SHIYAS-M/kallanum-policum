import '../core/utils/app_strings.dart';

/// Mandatory core roles that must exist exactly once in every game.
enum MandatoryRoleType {
  raja,
  manthri,
  police,
  kallan;

  static MandatoryRoleType? fromString(String? value) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return null;
  }
}

/// Character role definition (mandatory or host-created custom role).
class GameRole {
  final String id;
  final String nameEn;
  final String nameMl;
  final String emoji;
  final int points;
  final bool isMandatory;
  final bool isLocked;
  final bool isEnabled;
  final MandatoryRoleType? mandatoryType;
  final String? specialAbility;

  const GameRole({
    required this.id,
    required this.nameEn,
    required this.nameMl,
    required this.emoji,
    required this.points,
    this.isMandatory = false,
    this.isLocked = false,
    this.isEnabled = true,
    this.mandatoryType,
    this.specialAbility,
  });

  String displayName(AppLanguage lang) {
    if (lang == AppLanguage.ml) {
      return nameMl.trim().isNotEmpty ? nameMl : nameEn;
    }
    return nameEn.trim().isNotEmpty ? nameEn : nameMl;
  }

  String dualDisplayName() {
    if (nameMl.trim().isEmpty || nameMl == nameEn) return nameEn;
    if (nameEn.trim().isEmpty) return nameMl;
    return '$nameMl ($nameEn)';
  }

  GameRole copyWith({
    String? id,
    String? nameEn,
    String? nameMl,
    String? emoji,
    int? points,
    bool? isMandatory,
    bool? isLocked,
    bool? isEnabled,
    MandatoryRoleType? mandatoryType,
    String? specialAbility,
  }) {
    return GameRole(
      id: id ?? this.id,
      nameEn: nameEn ?? this.nameEn,
      nameMl: nameMl ?? this.nameMl,
      emoji: emoji ?? this.emoji,
      points: points ?? this.points,
      isMandatory: isMandatory ?? this.isMandatory,
      isLocked: isLocked ?? this.isLocked,
      isEnabled: isEnabled ?? this.isEnabled,
      mandatoryType: mandatoryType ?? this.mandatoryType,
      specialAbility: specialAbility ?? this.specialAbility,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameEn': nameEn,
        'nameMl': nameMl,
        'emoji': emoji,
        'points': points,
        'isMandatory': isMandatory,
        'isLocked': isLocked,
        'isEnabled': isEnabled,
        'mandatoryType': mandatoryType?.name,
        'specialAbility': specialAbility,
      };

  factory GameRole.fromJson(Map<String, dynamic> json) {
    return GameRole(
      id: json['id'] as String,
      nameEn: json['nameEn'] as String? ?? '',
      nameMl: json['nameMl'] as String? ?? '',
      emoji: json['emoji'] as String? ?? 'shield',
      points: (json['points'] as num?)?.toInt() ?? 0,
      isMandatory: json['isMandatory'] as bool? ?? false,
      isLocked: json['isLocked'] as bool? ?? false,
      isEnabled: json['isEnabled'] as bool? ?? true,
      mandatoryType:
          MandatoryRoleType.fromString(json['mandatoryType'] as String?),
      specialAbility: json['specialAbility'] as String?,
    );
  }

  /// Default 4 mandatory characters present in every game.
  static List<GameRole> defaultMandatoryRoles({bool locked = true}) => [
        GameRole(
          id: 'role_raja',
          nameEn: 'Raja',
          nameMl: 'രാജാവ്',
          emoji: 'crown',
          points: 1000,
          isMandatory: true,
          isLocked: locked,
          isEnabled: true,
          mandatoryType: MandatoryRoleType.raja,
        ),
        GameRole(
          id: 'role_manthri',
          nameEn: 'Manthri',
          nameMl: 'മന്ത്രി',
          emoji: 'pillar',
          points: 800,
          isMandatory: true,
          isLocked: locked,
          isEnabled: true,
          mandatoryType: MandatoryRoleType.manthri,
        ),
        GameRole(
          id: 'role_police',
          nameEn: 'Police',
          nameMl: 'പോലീസ്',
          emoji: 'police',
          points: 500,
          isMandatory: true,
          isLocked: locked,
          isEnabled: true,
          mandatoryType: MandatoryRoleType.police,
        ),
        GameRole(
          id: 'role_kallan',
          nameEn: 'Kallan',
          nameMl: 'കള്ളൻ',
          emoji: 'kallan',
          points: 0,
          isMandatory: true,
          isLocked: locked,
          isEnabled: true,
          mandatoryType: MandatoryRoleType.kallan,
        ),
      ];

  /// Example custom characters the host can customize, toggle, or extend.
  static List<GameRole> presetCustomRoles() => const [
        GameRole(
          id: 'custom_sipahi',
          nameEn: 'Sipahi',
          nameMl: 'ശിപായി',
          emoji: 'shield',
          points: 400,
          isEnabled: true,
        ),
        GameRole(
          id: 'custom_kotwal',
          nameEn: 'Kotwal',
          nameMl: 'കൊത്വാൾ',
          emoji: 'sword',
          points: 300,
          isEnabled: true,
        ),
        GameRole(
          id: 'custom_guptacharan',
          nameEn: 'Guptacharan',
          nameMl: 'ഗുപ്തചരൻ',
          emoji: 'eye',
          points: 200,
          isEnabled: true,
        ),
        GameRole(
          id: 'custom_senapathi',
          nameEn: 'Senapathi',
          nameMl: 'സേനാപതി',
          emoji: 'medal',
          points: 100,
          isEnabled: true,
        ),
      ];
}
