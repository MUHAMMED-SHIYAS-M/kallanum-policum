import 'dart:math';

import '../core/constants/app_constants.dart';
import '../core/utils/app_strings.dart';
import '../models/game_role.dart';
import '../models/player.dart';

/// Validation result for the current player & character configuration.
class RoleSetupValidation {
  final bool isValid;
  final String? errorMessageEn;
  final String? errorMessageMl;
  final int missingCustomCount;

  const RoleSetupValidation({
    required this.isValid,
    this.errorMessageEn,
    this.errorMessageMl,
    this.missingCustomCount = 0,
  });

  String? message(AppLanguage lang) =>
      lang == AppLanguage.ml ? errorMessageMl : errorMessageEn;
}

/// Validates role configuration and distributes secret roles each round.
class RoleManager {
  RoleManager({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  RoleSetupValidation validateSetup({
    required int playerCount,
    required List<GameRole> roles,
    required bool allowDuplicateCustomRoles,
  }) {
    if (playerCount < AppConstants.minPlayers) {
      return RoleSetupValidation(
        isValid: false,
        errorMessageEn:
            'At least ${AppConstants.minPlayers} players are required (currently $playerCount).',
        errorMessageMl:
            'കുറഞ്ഞത് ${AppConstants.minPlayers} കളിക്കാർ വേണം (ഇപ്പോൾ $playerCount).',
      );
    }

    for (final type in MandatoryRoleType.values) {
      final count = roles
          .where((r) => r.isMandatory && r.mandatoryType == type && r.isEnabled)
          .length;
      if (count != 1) {
        return RoleSetupValidation(
          isValid: false,
          errorMessageEn:
              'Exactly one mandatory ${type.name} character is required.',
          errorMessageMl:
              '${type.name} എന്ന നിർബന്ധിത കഥാപാത്രം കൃത്യമായി ഒരെണ്ണം വേണം.',
        );
      }
    }

    final neededCustom = playerCount - AppConstants.minPlayers;
    if (neededCustom <= 0) {
      return const RoleSetupValidation(isValid: true);
    }

    final enabledCustom =
        roles.where((r) => !r.isMandatory && r.isEnabled).toList();

    if (allowDuplicateCustomRoles) {
      if (enabledCustom.isEmpty) {
        return RoleSetupValidation(
          isValid: false,
          missingCustomCount: 1,
          errorMessageEn:
              'Enable or add at least 1 custom character for $playerCount players.',
          errorMessageMl:
              '$playerCount കളിക്കാർക്കായി കുറഞ്ഞത് 1 അധിക കഥാപാത്രമെങ്കിലും ചേർക്കുക.',
        );
      }
      return const RoleSetupValidation(isValid: true);
    }

    if (enabledCustom.length < neededCustom) {
      final missing = neededCustom - enabledCustom.length;
      return RoleSetupValidation(
        isValid: false,
        missingCustomCount: missing,
        errorMessageEn:
            'Need $missing more custom character${missing == 1 ? '' : 's'} for $playerCount players (or enable duplicates).',
        errorMessageMl:
            '$playerCount കളിക്കാർക്കായി $missing അധിക കഥാപാത്രം കൂടി വേണം (അല്ലെങ്കിൽ ഡ്യൂപ്ലിക്കേറ്റ് അനുവദിക്കുക).',
      );
    }

    return const RoleSetupValidation(isValid: true);
  }

  /// Builds the exact deck of [players.length] roles and shuffles randomly.
  Map<String, GameRole> distributeRoles({
    required List<Player> players,
    required List<GameRole> roles,
    required bool allowDuplicateCustomRoles,
  }) {
    final validation = validateSetup(
      playerCount: players.length,
      roles: roles,
      allowDuplicateCustomRoles: allowDuplicateCustomRoles,
    );
    if (!validation.isValid) {
      throw StateError(validation.errorMessageEn ?? 'Invalid role configuration');
    }

    final mandatoryDeck = <GameRole>[];
    for (final type in MandatoryRoleType.values) {
      mandatoryDeck.add(
        roles.firstWhere(
          (r) => r.isMandatory && r.mandatoryType == type && r.isEnabled,
        ),
      );
    }

    final neededCustom = players.length - mandatoryDeck.length;
    final customPool =
        roles.where((r) => !r.isMandatory && r.isEnabled).toList()
          ..shuffle(_random);

    final selectedCustom = <GameRole>[];
    if (neededCustom > 0) {
      if (!allowDuplicateCustomRoles) {
        selectedCustom.addAll(customPool.take(neededCustom));
      } else {
        for (int i = 0; i < neededCustom; i++) {
          selectedCustom.add(customPool[i % customPool.length]);
        }
      }
    }

    final deck = [...mandatoryDeck, ...selectedCustom]..shuffle(_random);
    final assignments = <String, GameRole>{};
    for (int i = 0; i < players.length; i++) {
      assignments[players[i].id] = deck[i];
    }
    return assignments;
  }
}
