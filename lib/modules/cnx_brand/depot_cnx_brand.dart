import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noyau/api/exceptions_reseau.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fournisseurs_noyau.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import 'modeles_cnx_brand.dart';

// Appels à l'API de CNX Brand, mêmes routes que le site web (fonctionnalites/cnx-brand/api).
// Le client consulte seulement : ajout, modification et catégories sont réservés à l'équipe CNX.
class DepotCnxBrand {
  const DepotCnxBrand(this._dio);

  final Dio _dio;

  Future<Resultat<List<CategorieBrand>>> categories() => appelerApi(() async {
    final reponse = await _dio.get<dynamic>('/cnx-brand-categories');
    return _liste(
      reponse.data,
    ).map(CategorieBrand.depuisJson).where((c) => c.nom.isNotEmpty).toList();
  });

  // Une page filtrée côté serveur : recherche, catégorie, mis en avant seulement.
  Future<Resultat<PageBrand>> documents({
    String? recherche,
    int? idCategorie,
    bool enAvantSeulement = false,
    int page = 1,
  }) => appelerApi(() async {
    final reponse = await _dio.get<dynamic>(
      '/cnx-brand-assets',
      queryParameters: {
        if (recherche != null && recherche.trim().isNotEmpty) 'q': recherche.trim(),
        'category_id': ?idCategorie,
        if (enAvantSeulement) 'featured': 1,
        'page': page,
      },
    );
    return pageDepuisJson(reponse.data);
  });

  Future<List<DocumentBrand>> documentsMisEnAvant() async {
    final tousDocuments = <DocumentBrand>[];
    var page = 1;
    var derniere = 1;
    do {
      final resultat = (await documents(enAvantSeulement: true, page: page)).deballer();
      tousDocuments.addAll(resultat.documents);
      derniere = resultat.derniere;
      page++;
    } while (page <= derniere);
    return tousDocuments;
  }

  // Accepte une liste directe ou { data: [...] }.
  static List<Map<String, dynamic>> _liste(Object? corps) {
    final valeur = corps is Map ? corps['data'] : corps;
    return valeur is List
        ? valeur.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : const [];
  }
}

// Accepte les formes paginées Laravel ou l'enveloppe utilisée par CNX Brand.
PageBrand pageDepuisJson(Object? corps) {
  final paginateur = corps is Map && corps['data'] is Map ? corps['data'] as Map : corps;
  if (paginateur is List) {
    final documents = paginateur
        .whereType<Map>()
        .map((d) => DocumentBrand.depuisJson(Map<String, dynamic>.from(d)))
        .toList();
    return PageBrand(documents: documents, derniere: 1, total: documents.length);
  }
  if (paginateur is! Map) return const PageBrand(documents: [], derniere: 1, total: 0);
  final brut =
      paginateur['data'] ?? paginateur['assets'] ?? paginateur['documents'] ?? paginateur['items'];
  final documents = brut is List
      ? brut
            .whereType<Map>()
            .map((d) => DocumentBrand.depuisJson(Map<String, dynamic>.from(d)))
            .toList()
      : <DocumentBrand>[];
  final meta = paginateur['meta'];
  final derniere = paginateur['last_page'] ?? (meta is Map ? meta['last_page'] : null);
  final total = paginateur['total'] ?? (meta is Map ? meta['total'] : null);
  return PageBrand(
    documents: documents,
    derniere: (derniere as num?)?.toInt() ?? 1,
    total: (total as num?)?.toInt() ?? documents.length,
  );
}

final depotCnxBrandProvider = Provider<DepotCnxBrand>(
  (ref) => DepotCnxBrand(ref.read(dioProvider)),
);

final categoriesBrandProvider = FutureProvider.autoDispose<List<CategorieBrand>>((ref) async {
  return (await ref.read(depotCnxBrandProvider).categories()).deballer();
});

// Relus à chaque ouverture du menu ou de la page.
final misEnAvantBrandProvider = FutureProvider.autoDispose<List<DocumentBrand>>((ref) async {
  return ref.read(depotCnxBrandProvider).documentsMisEnAvant();
});

// Documents mis en avant déjà ouverts par l'utilisateur, gardés sur le téléphone.
class DocumentsBrandVus extends AsyncNotifier<Set<int>> {
  @override
  Future<Set<int>> build() async {
    final id = ref.watch(utilisateurConnecteProvider).value?.id;
    if (id == null) return {};
    return ref.read(preferencesLocalesProvider).documentsBrandVus(id);
  }

  Future<void> marquerVu(int idDocument) async {
    final id = ref.read(utilisateurConnecteProvider).value?.id;
    final vus = state.value ?? <int>{};
    if (id == null || vus.contains(idDocument)) return;
    final suivants = {...vus, idDocument};
    state = AsyncData(suivants);
    await ref.read(preferencesLocalesProvider).enregistrerDocumentsBrandVus(id, suivants);
  }
}

final documentsBrandVusProvider = AsyncNotifierProvider<DocumentsBrandVus, Set<int>>(
  DocumentsBrandVus.new,
);

// Vrai si un document mis en avant n'a pas encore été ouvert : point vert dans le menu.
final nouveauteBrandProvider = Provider.autoDispose<bool>((ref) {
  final enAvant = ref.watch(misEnAvantBrandProvider).value;
  final vus = ref.watch(documentsBrandVusProvider).value;
  if (enAvant == null || vus == null) return false;
  return enAvant.any((d) => !vus.contains(d.id));
});
