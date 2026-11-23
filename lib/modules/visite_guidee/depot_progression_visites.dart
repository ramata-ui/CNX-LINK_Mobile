import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'modeles_visite.dart';

// Progression des visites, gardée sur le téléphone pour chaque compte.
// Comme sur le site, les routes serveur (GET/PUT /me/onboarding) ne sont pas
// encore prêtes : rien n'est envoyé tant qu'elles n'existent pas.
class DepotProgressionVisites {
  const DepotProgressionVisites(this._preferences);

  final SharedPreferencesAsync _preferences;

  String _cle(int idUtilisateur) => 'cnx_visites_v1_$idUtilisateur';

  Future<ProgressionVisites> lire(int idUtilisateur) async {
    try {
      final brut = await _preferences.getString(_cle(idUtilisateur));
      final json = brut == null ? null : jsonDecode(brut);
      if (json is! Map) return {};
      return {
        for (final entree in json.entries)
          if (entree.value is Map)
            '${entree.key}': EnregistrementVisite.depuisJson(
              Map<String, dynamic>.from(entree.value as Map),
            ),
      };
    } on Exception {
      // Stockage illisible ou indisponible : on repart de zéro, la visite n'est jamais bloquée.
      return {};
    }
  }

  Future<void> enregistrer(int idUtilisateur, ProgressionVisites progression) async {
    try {
      await _preferences.setString(
        _cle(idUtilisateur),
        jsonEncode({for (final e in progression.entries) e.key: e.value.versJson()}),
      );
    } on Exception {
      // Écriture impossible : la progression reste en mémoire pour ce lancement.
    }
  }
}

final depotProgressionVisitesProvider = Provider<DepotProgressionVisites>(
  (ref) => DepotProgressionVisites(SharedPreferencesAsync()),
);
