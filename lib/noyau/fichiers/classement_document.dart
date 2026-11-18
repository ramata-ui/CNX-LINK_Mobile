import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/exceptions_reseau.dart';
import '../api/resultat.dart';
import '../fournisseurs_noyau.dart';
import '../theme/couleurs.dart';
import 'drive.dart';
import 'gestion_fichiers.dart';

// Classement d'un fichier déposé, comme le composant de dépôt du site web
// (fonctionnalites/documents/composants/classement) : catégorie, sous-catégorie
// facultative, puis type de document de la catégorie. Le type est obligatoire dès
// que la catégorie en propose ; une catégorie qui n'en a qu'un le choisit d'office.

int? _entier(Object? valeur) => valeur is int ? valeur : int.tryParse('${valeur ?? ''}');

String _texte(Object? valeur) => valeur is String ? valeur.trim() : '';

class ElementClassement {
  const ElementClassement({
    required this.id,
    required this.code,
    required this.libelle,
    this.idCategorie,
    this.ordre = 0,
  });

  final int id;
  final String code;
  final String libelle;

  // Catégorie de rattachement (sous-catégorie ou type de document).
  final int? idCategorie;
  final int ordre;

  factory ElementClassement.depuisJson(Map<String, dynamic> json) => ElementClassement(
    id: _entier(json['id']) ?? 0,
    code: _texte(json['code']),
    libelle: _texte(json['label']).isNotEmpty ? _texte(json['label']) : _texte(json['name']),
    idCategorie: _entier(json['category_id']),
    ordre: _entier(json['display_order']) ?? 0,
  );
}

class TaxonomieDocuments {
  const TaxonomieDocuments({
    required this.categories,
    required this.sousCategories,
    required this.types,
  });

  final List<ElementClassement> categories;
  final List<ElementClassement> sousCategories;
  final List<ElementClassement> types;

  List<ElementClassement> sousCategoriesDe(int? idCategorie) =>
      sousCategories.where((s) => s.idCategorie == idCategorie).toList()
        ..sort((a, b) => a.ordre.compareTo(b.ordre));

  List<ElementClassement> typesDe(int? idCategorie) =>
      types.where((t) => t.idCategorie == idCategorie).toList()..sort(
        (a, b) => a.ordre != b.ordre ? a.ordre.compareTo(b.ordre) : a.libelle.compareTo(b.libelle),
      );
}

// Catégorie proposée d'office pour un module : codes ou libellés reconnus, du plus précis au plus large.
const _indicesCategorie = {
  'support': ['support', 'demandes-de-support', 'demande-de-support', 'requete', 'requetes'],
};

String _normaliser(String valeur) => valeur
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c')
    .trim()
    .replaceAll(RegExp(r'[\s_]+'), '-');

ElementClassement? categorieSuggeree(String module, List<ElementClassement> categories) {
  for (final indice in _indicesCategorie[module] ?? const <String>[]) {
    final trouvee = categories
        .where((c) => _normaliser(c.code) == indice || _normaliser(c.libelle) == indice)
        .firstOrNull;
    if (trouvee != null) return trouvee;
  }
  return null;
}

// Classement choisi pour un fichier.
class ClassementDocument {
  const ClassementDocument({
    this.idCategorie,
    this.idSousCategorie,
    this.codeType,
    this.libelleType,
    this.libelleCategorie,
  });

  final int? idCategorie;
  final int? idSousCategorie;
  final String? codeType;
  final String? libelleType;
  final String? libelleCategorie;

  // « Support · Capture d'écran » : rappel du classement choisi.
  String get resume => [?libelleCategorie, ?libelleType].join(' · ');

  // Champs envoyés avec le fichier : `{prefixe}_category_id`, `_subcategory_id`, `_document_type`.
  Map<String, String> champs(String prefixe) => {
    if (idCategorie != null) '${prefixe}_category_id': '$idCategorie',
    if (idSousCategorie != null) '${prefixe}_subcategory_id': '$idSousCategorie',
    '${prefixe}_document_type': ?codeType,
  };
}

// Fichier choisi sur le téléphone, avec son classement.
class FichierClasse {
  const FichierClasse(File this.fichier, ClassementDocument this.classement) : drive = null;

  // Document déjà dans le Drive, rattaché par son id : ni copie, ni classement à choisir.
  const FichierClasse.duDrive(DocumentDrive this.drive) : fichier = null, classement = null;

  final File? fichier;
  final ClassementDocument? classement;
  final DocumentDrive? drive;

  String get nom => drive?.nom ?? fichier!.uri.pathSegments.last;

  // « devis.pdf · Offre » : nom et type choisi, pour la pastille du fichier joint.
  String get libelle => switch ((drive, classement?.libelleType)) {
    (DocumentDrive(), _) => '$nom · Drive',
    (_, final type?) => '$nom · $type',
    _ => nom,
  };

  // Ajoute la pièce au formulaire : `{champ}` et son classement pour un fichier,
  // `{champ}_document_id` pour un document du Drive (exclusif avec le fichier).
  Future<void> ajouterA(FormData donnees, String champ) async {
    final id = drive?.idDocument;
    if (id != null) {
      donnees.fields.add(MapEntry('${champ}_document_id', '$id'));
      return;
    }
    donnees.fields.addAll(classement!.champs(champ).entries);
    donnees.files.add(MapEntry(champ, await versEnvoi(fichier!)));
  }
}

// Comme sur le site web, toute pièce jointe passe par le Drive : on choisit un
// document déjà présent, ou on importe un fichier du téléphone, qui est déposé et
// classé dans le Drive puis joint par son id. null si l'utilisateur renonce.
Future<FichierClasse?> choisirFichierClasse(
  BuildContext context,
  WidgetRef ref, {
  required String module,
}) async {
  final choisi = (await choisirDansDrive(context, nombreMax: 1, module: module)).firstOrNull;
  if (choisi == null || !context.mounted) return null;
  if (choisi.parReference) return FichierClasse.duDrive(choisi);
  // Pièce sans id (ancienne pièce jointe) : copiée, puis classée comme un fichier.
  final copie = await ref.read(depotDriveProvider).copie(choisi);
  if (copie is! Succes<File> || !context.mounted) return null;
  final classement = await choisirClassement(context, nomFichier: choisi.nom, module: module);
  return classement == null ? null : FichierClasse(copie.donnee, classement);
}

// Catégories, sous-catégories et types, lus une fois et partagés.
final taxonomieDocumentsProvider = FutureProvider<TaxonomieDocuments>((ref) async {
  final dio = ref.read(dioProvider);
  final resultat = await appelerApi(() async {
    final reponses = await Future.wait([
      dio.get<dynamic>('/document-categories'),
      dio.get<dynamic>('/document-subcategories'),
      dio.get<dynamic>('/document-types'),
    ]);
    List<ElementClassement> lire(Response<dynamic> reponse) {
      final corps = reponse.data;
      final liste = corps is Map ? corps['data'] : corps;
      return liste is List
          ? liste
                .whereType<Map>()
                .map((e) => ElementClassement.depuisJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [];
    }

    return TaxonomieDocuments(
      categories: lire(reponses[0]),
      sousCategories: lire(reponses[1]),
      types: lire(reponses[2]).where((t) => t.code.isNotEmpty).toList(),
    );
  });
  return resultat.deballer();
});

// Ouvre la fenêtre de classement d'un fichier ; null si l'utilisateur renonce.
Future<ClassementDocument?> choisirClassement(
  BuildContext context, {
  required String nomFichier,
  required String module,
  String libelleBouton = 'Joindre le fichier',
  ClassementDocument? initial,
}) {
  return showModalBottomSheet<ClassementDocument>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FenetreClassement(
      nomFichier: nomFichier,
      module: module,
      libelleBouton: libelleBouton,
      initial: initial,
    ),
  );
}

class _FenetreClassement extends ConsumerStatefulWidget {
  const _FenetreClassement({
    required this.nomFichier,
    required this.module,
    required this.libelleBouton,
    this.initial,
  });

  final String nomFichier;
  final String module;
  final String libelleBouton;

  // Classement déjà choisi, repris à la réouverture.
  final ClassementDocument? initial;

  @override
  ConsumerState<_FenetreClassement> createState() => _FenetreClassementState();
}

class _FenetreClassementState extends ConsumerState<_FenetreClassement> {
  int? _idCategorie;
  int? _idSousCategorie;
  String? _codeType;
  bool _suggestionFaite = false;

  void _proposer(TaxonomieDocuments taxonomie) {
    if (_suggestionFaite) return;
    _suggestionFaite = true;
    final initial = widget.initial;
    if (initial != null && initial.idCategorie != null) {
      _idCategorie = initial.idCategorie;
      _idSousCategorie = initial.idSousCategorie;
      _codeType = initial.codeType;
      return;
    }
    _idCategorie = categorieSuggeree(widget.module, taxonomie.categories)?.id;
    _typeUnique(taxonomie);
  }

  // Une catégorie qui n'a qu'un type le choisit d'office.
  void _typeUnique(TaxonomieDocuments taxonomie) {
    final types = taxonomie.typesDe(_idCategorie);
    _codeType = types.length == 1 ? types.first.code : null;
  }

  @override
  Widget build(BuildContext context) {
    final taxonomie = ref.watch(taxonomieDocumentsProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: taxonomie.when(
        loading: () => const SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator(color: CouleursCnx.primaire)),
        ),
        error: (erreur, _) => SizedBox(
          height: 160,
          child: Center(
            child: Text(
              '$erreur',
              textAlign: TextAlign.center,
              style: const TextStyle(color: CouleursCnx.erreur),
            ),
          ),
        ),
        data: (taxonomie) {
          _proposer(taxonomie);
          final sousCategories = taxonomie.sousCategoriesDe(_idCategorie);
          final types = taxonomie.typesDe(_idCategorie);
          // Sans catalogue, le fichier part sans classement, comme sur le site web.
          final sansCatalogue = taxonomie.categories.isEmpty;
          final pret =
              sansCatalogue || (_idCategorie != null && (types.isEmpty || _codeType != null));

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Classer le fichier',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                widget.nomFichier,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
              ),
              const SizedBox(height: 16),
              _Liste<int>(
                libelle: '1. Catégorie',
                indication: 'Choisir la catégorie',
                valeur: _idCategorie,
                options: [for (final c in taxonomie.categories) (valeur: c.id, libelle: c.libelle)],
                surChoix: (id) => setState(() {
                  _idCategorie = id;
                  _idSousCategorie = null;
                  _typeUnique(taxonomie);
                }),
              ),
              const SizedBox(height: 12),
              _Liste<int>(
                key: ValueKey('sous-$_idCategorie'),
                libelle: '2. Sous-catégorie (facultatif)',
                indication: _idCategorie == null
                    ? "Choisir d'abord la catégorie"
                    : sousCategories.isEmpty
                    ? 'Aucune pour cette catégorie'
                    : 'Aucune',
                valeur: _idSousCategorie,
                options: [for (final s in sousCategories) (valeur: s.id, libelle: s.libelle)],
                surChoix: sousCategories.isEmpty
                    ? null
                    : (id) => setState(() => _idSousCategorie = id),
              ),
              const SizedBox(height: 12),
              _Liste<String>(
                key: ValueKey('type-$_idCategorie-${types.length}'),
                libelle: types.isEmpty ? '3. Type de document' : '3. Type de document *',
                indication: _idCategorie == null
                    ? "Choisir d'abord la catégorie"
                    : types.isEmpty
                    ? 'Aucun pour cette catégorie'
                    : 'Choisir le type',
                valeur: _codeType,
                options: [for (final t in types) (valeur: t.code, libelle: t.libelle)],
                surChoix: types.isEmpty ? null : (code) => setState(() => _codeType = code),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: pret
                    ? () => Navigator.pop(
                        context,
                        ClassementDocument(
                          idCategorie: _idCategorie,
                          idSousCategorie: _idSousCategorie,
                          codeType: _codeType,
                          libelleType: types.where((t) => t.code == _codeType).firstOrNull?.libelle,
                          libelleCategorie: taxonomie.categories
                              .where((c) => c.id == _idCategorie)
                              .firstOrNull
                              ?.libelle,
                        ),
                      )
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: CouleursCnx.primaire,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  widget.libelleBouton,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Liste<T> extends StatelessWidget {
  const _Liste({
    super.key,
    required this.libelle,
    required this.indication,
    required this.valeur,
    required this.options,
    required this.surChoix,
  });

  final String libelle;
  final String indication;
  final T? valeur;
  final List<({T valeur, String libelle})> options;
  final ValueChanged<T?>? surChoix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          libelle,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: CouleursCnx.texteCorps,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<T>(
          initialValue: valeur,
          isExpanded: true,
          hint: Text(indication),
          borderRadius: BorderRadius.circular(12),
          items: [
            for (final option in options)
              DropdownMenuItem(
                value: option.valeur,
                child: Text(option.libelle, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: surChoix,
        ),
      ],
    );
  }
}
