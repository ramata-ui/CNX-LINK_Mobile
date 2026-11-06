import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';

// Pages légales du site web (Termes et services, Politique de confidentialité),
// lisibles sans connexion : GET /legal-pages/{slug}.
abstract final class SlugsLegaux {
  static const termes = 'terms-of-service';
  static const confidentialite = 'privacy-policy';
}

class PageLegale {
  const PageLegale({required this.titre, required this.contenu, this.miseAJour});

  final String titre;

  // HTML produit par l'éditeur du site web ; null si la page est vide.
  final String? contenu;
  final DateTime? miseAJour;

  factory PageLegale.depuisJson(Map<String, dynamic> json) => PageLegale(
    titre: json['title'] as String? ?? '',
    contenu: json['content'] as String?,
    miseAJour: DateTime.tryParse(json['updated_at'] as String? ?? '')?.toLocal(),
  );
}

class DepotPagesLegales {
  const DepotPagesLegales(this._dio);

  final Dio _dio;

  Future<Resultat<PageLegale>> page(String slug) {
    return appelerApi(() async {
      final reponse = await _dio.get<Map<String, dynamic>>('/legal-pages/$slug');
      final donnees = reponse.data?['data'];
      return PageLegale.depuisJson(donnees is Map<String, dynamic> ? donnees : const {});
    });
  }
}

final depotPagesLegalesProvider = Provider((ref) => DepotPagesLegales(ref.watch(dioProvider)));

final pageLegaleProvider = FutureProvider.autoDispose.family<PageLegale, String>((ref, slug) async {
  final resultat = await ref.read(depotPagesLegalesProvider).page(slug);
  return switch (resultat) {
    Succes(:final donnee) => donnee,
    Echec(:final erreur) => throw erreur,
  };
});
