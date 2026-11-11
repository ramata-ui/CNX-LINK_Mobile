import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../composants/defilement.dart';
import '../../composants/etats_affichage.dart';
import '../api/exceptions_reseau.dart';
import '../api/resultat.dart';
import '../configuration/environnement.dart';
import '../format/format_cnx.dart';
import '../fournisseurs_noyau.dart';
import '../theme/couleurs.dart';
import 'gestion_fichiers.dart';

// Le Drive de CNX LINK, comme la fenêtre « Joindre un fichier » du site web
// (fonctionnalites/documents, selecteur-drive) : tout ce que le compte peut lire,
// en une seule liste. GET /documents couvre les modules avec l'id de chaque
// document ; l'agrégat /user-media complète avec ce qu'il ne renverrait pas.
// Un document qui a un id est joint par RÉFÉRENCE (son id part au serveur,
// jamais une copie) ; les autres sont téléchargés puis joints comme un fichier.

enum SourceDrive {
  documents('Documents'),
  projet('Projets'),
  discussion('Discussions'),
  annonce('Annonces'),
  requete('Requêtes'),
  autre('Autres');

  const SourceDrive(this.libelle);

  final String libelle;
}

class DocumentDrive {
  const DocumentDrive({
    required this.cle,
    required this.nom,
    required this.extension,
    required this.source,
    this.origine,
    this.date,
    this.taille,
    this.idDocument,
    this.url,
    this.nomStocke = '',
  });

  final String cle;
  final String nom;
  final String extension;
  final SourceDrive source;

  // « Projet Alpha », « Demande REQ-12 »…
  final String? origine;
  final DateTime? date;
  final int? taille;

  // Id de la ligne `documents` : rattachement par référence possible.
  final int? idDocument;

  // Adresse du fichier, pour une copie quand il n'y a pas d'id.
  final String? url;

  // Nom du fichier stocké : reconnaît une même pièce renvoyée par les deux sources.
  final String nomStocke;

  bool get parReference => idDocument != null;
}

String _texte(Object? v) => v is String ? v.trim() : '';
int? _entier(Object? v) => v is int ? v : int.tryParse('${v ?? ''}');
List<Map<String, dynamic>> _liste(Object? v) => v is List ? [for (final e in v) if (e is Map) Map<String, dynamic>.from(e)] : const [];
String _nomStocke(String? valeur) => (valeur ?? '').split('?').first.split('/').last;
String _extension(String nom) => nom.contains('.') ? nom.split('.').last.toLowerCase() : '';

// Retire le préfixe technique des noms stockés (« 1712345678_devis.pdf » → « devis.pdf »).
String _nomPropre(String nom) => nom.replaceFirst(RegExp(r'^\d{9,}[_-]'), '');

String _avecExtension(String nom, String extension) => extension.isEmpty || _extension(nom).isNotEmpty ? nom : '$nom.$extension';

SourceDrive _sourceDeLiaison(String type) {
  final v = type.toLowerCase();
  if (v.isEmpty) return SourceDrive.documents;
  if (v.contains('project')) return SourceDrive.projet;
  if (v.contains('message') || v.contains('discussion')) return SourceDrive.discussion;
  if (v.contains('event') || v.contains('announcement')) return SourceDrive.annonce;
  if (v.contains('request')) return SourceDrive.requete;
  return SourceDrive.autre;
}

SourceDrive _sourceDeType(String type) => switch (type) {
      'project' => SourceDrive.projet,
      'discussion' || 'message' => SourceDrive.discussion,
      'event' || 'announcement' => SourceDrive.annonce,
      'request' || 'request_comment' => SourceDrive.requete,
      _ => SourceDrive.autre,
    };

DocumentDrive documentDepuisModule(Map<String, dynamic> json) {
  final nom = _texte(json['name']);
  final extension = (_texte(json['extension']).isNotEmpty ? _texte(json['extension']) : _extension(nom)).toLowerCase();
  final projet = json['project'];
  final origine = _texte(json['project_name']).isNotEmpty ? _texte(json['project_name']) : (projet is Map ? _texte(projet['name']) : '');
  return DocumentDrive(
    cle: 'doc-${json['id']}',
    nom: _avecExtension(_nomPropre(nom.isEmpty ? 'Document' : nom), extension),
    extension: extension,
    source: _sourceDeLiaison(_texte(json['linkable_type'])),
    origine: origine.isEmpty ? null : origine,
    date: DateTime.tryParse(_texte(json['updated_at']).isNotEmpty ? _texte(json['updated_at']) : _texte(json['created_at']))?.toLocal(),
    taille: _entier(json['size_bytes']),
    idDocument: _entier(json['id']),
    url: _texte(json['url']).isEmpty ? null : _texte(json['url']),
    nomStocke: _nomStocke(_texte(json['storage_path']).isNotEmpty ? _texte(json['storage_path']) : _texte(json['url'])),
  );
}

DocumentDrive? documentDepuisAgregat(Map<String, dynamic> json, int index) {
  final url = _texte(json['url']);
  if (url.isEmpty) return null;
  final stocke = _nomStocke(url);
  final extension = (_texte(json['extension']).isNotEmpty ? _texte(json['extension']) : _extension(stocke)).toLowerCase();
  final titre = _texte(json['title']);
  final ticket = _texte(json['ticket_number']);
  final projet = _texte(json['project_name']);
  return DocumentDrive(
    cle: 'agg-$url-$index',
    nom: _avecExtension(_nomPropre(titre.isEmpty ? stocke : titre), extension),
    extension: extension,
    source: _sourceDeType(_texte(json['source_type'])),
    origine: projet.isNotEmpty ? projet : (ticket.isNotEmpty ? 'Demande $ticket' : null),
    date: DateTime.tryParse(_texte(json['date']))?.toLocal(),
    taille: _entier(json['size_bytes']),
    idDocument: _entier(json['document_id']),
    url: url,
    nomStocke: stocke,
  );
}

// Fusion des deux sources : une pièce déjà renvoyée par GET /documents n'est pas
// reprise de l'agrégat ; le plus récent d'abord.
List<DocumentDrive> fusionnerDrive(List<DocumentDrive> module, List<DocumentDrive> agregat) {
  final nomsConnus = {for (final d in module) if (d.nomStocke.isNotEmpty) d.nomStocke};
  final idsConnus = {for (final d in module) ?d.idDocument};
  final enPlus = agregat.where((d) => !nomsConnus.contains(d.nomStocke) && (d.idDocument == null || !idsConnus.contains(d.idDocument)));
  return [...module, ...enPlus]..sort((a, b) => (b.date ?? DateTime(1970)).compareTo(a.date ?? DateTime(1970)));
}

class DepotDrive {
  const DepotDrive(this._dio);

  final Dio _dio;

  static const _parPage = 100;

  Future<List<DocumentDrive>> _module() async {
    final documents = <DocumentDrive>[];
    for (var page = 1; page <= 20; page++) {
      final corps = (await _dio.get<dynamic>('/documents', queryParameters: {'page': page, 'per_page': _parPage})).data;
      final conteneur = corps is Map && corps['data'] is Map ? corps['data'] as Map : corps;
      final lot = conteneur is List ? _liste(conteneur) : _liste(conteneur is Map ? conteneur['data'] : null);
      documents.addAll(lot.map(documentDepuisModule));
      final courante = conteneur is Map ? conteneur['current_page'] : null;
      final derniere = conteneur is Map ? conteneur['last_page'] : null;
      if (lot.isEmpty || courante is! int || derniere is! int || courante >= derniere) break;
    }
    return documents;
  }

  Future<List<DocumentDrive>> _agregat() async {
    final documents = <DocumentDrive>[];
    for (var page = 1; page <= 50; page++) {
      final corps = (await _dio.get<dynamic>('/user-media', queryParameters: {'page': page, 'per_page': _parPage})).data;
      final interieur = corps is Map ? corps['data'] : null;
      final lot = _liste(interieur is Map ? interieur['documents'] : (corps is Map ? corps['documents'] : null));
      for (final (i, entree) in lot.indexed) {
        final document = documentDepuisAgregat(entree, documents.length + i);
        if (document != null) documents.add(document);
      }
      final total = corps is Map ? corps['total_count'] : null;
      if (lot.isEmpty || (total is int ? documents.length >= total : lot.length < _parPage)) break;
    }
    return documents;
  }

  // Une source en échec n'empêche pas l'autre de s'afficher ; si les deux échouent, l'erreur remonte.
  Future<Resultat<List<DocumentDrive>>> documents() async {
    final resultats = await Future.wait([appelerApi(_module), appelerApi(_agregat)]);
    if (resultats.every((r) => r is Echec)) return Echec((resultats.first as Echec<List<DocumentDrive>>).erreur);
    List<DocumentDrive> de(Resultat<List<DocumentDrive>> r) => r is Succes<List<DocumentDrive>> ? r.donnee : const [];
    return Succes(fusionnerDrive(de(resultats[0]), de(resultats[1])));
  }

  // Copie locale d'un document sans id, pour l'envoyer comme un fichier.
  Future<Resultat<File>> copie(DocumentDrive document) => appelerApi(() async {
        final adresse = document.idDocument != null
            ? '/documents/${document.idDocument}/download'
            : (document.source == SourceDrive.requete ? '/requests/attachment/${document.nomStocke}' : Environnement.urlFichier(document.url ?? ''));
        final reponse = await _dio.get<List<int>>(adresse, options: Options(responseType: ResponseType.bytes));
        final dossier = Directory('${(await getTemporaryDirectory()).path}/cnx_drive');
        await dossier.create(recursive: true);
        final fichier = File('${dossier.path}/${document.nom.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')}');
        return fichier.writeAsBytes(reponse.data ?? const []);
      });
}

final depotDriveProvider = Provider<DepotDrive>((ref) => DepotDrive(ref.read(dioProvider)));

// Relu à chaque ouverture du Drive.
final documentsDriveProvider = FutureProvider.autoDispose<List<DocumentDrive>>((ref) async {
  return (await ref.read(depotDriveProvider).documents()).deballer();
});

// ——— Choix de la source et fenêtre du Drive ———

enum SourceFichier { appareil, drive }

// « Depuis le téléphone » ou « Depuis mon Drive CNX LINK » ; null si l'utilisateur renonce.
Future<SourceFichier?> choisirSourceFichier(BuildContext context) => showModalBottomSheet<SourceFichier>(
      context: context,
      showDragHandle: true,
      backgroundColor: CouleursCnx.surface,
      builder: (contexte) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Joindre un fichier', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const _PastilleIcone(Icons.phone_android_rounded),
              title: const Text('Depuis le téléphone', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Un fichier enregistré sur cet appareil'),
              onTap: () => Navigator.of(contexte).pop(SourceFichier.appareil),
            ),
            ListTile(
              leading: const _PastilleIcone(Icons.folder_shared_outlined),
              title: const Text('Depuis mon Drive CNX LINK', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Un document déjà présent dans CNX LINK'),
              onTap: () => Navigator.of(contexte).pop(SourceFichier.drive),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

class _PastilleIcone extends StatelessWidget {
  const _PastilleIcone(this.icone);

  final IconData icone;

  @override
  Widget build(BuildContext context) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: CouleursCnx.primaireClair, borderRadius: BorderRadius.circular(12)),
        child: Icon(icone, color: CouleursCnx.primaire),
      );
}

// Ouvre le Drive ; renvoie les documents choisis (au plus `nombreMax`), ou une liste vide.
Future<List<DocumentDrive>> choisirDansDrive(BuildContext context, {int nombreMax = 10}) async =>
    await Navigator.of(context).push<List<DocumentDrive>>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => _EcranDrive(nombreMax: nombreMax)),
    ) ??
    const [];

// Pièces jointes choisies : fichiers locaux à envoyer, et documents du Drive à rattacher par id.
typedef PiecesJointes = ({List<File> fichiers, List<int> idsDrive});

// Choix complet pour un envoi qui accepte plusieurs pièces (échanges, dépôt dans un projet) :
// source, puis fichiers du téléphone ou documents du Drive. Un document du Drive sans id
// est téléchargé et joint comme un fichier. null si l'utilisateur renonce.
Future<PiecesJointes?> choisirPiecesJointes(BuildContext context, WidgetRef ref, {int nombreMax = 10}) async {
  final source = await choisirSourceFichier(context);
  if (source == null || !context.mounted) return null;
  if (source == SourceFichier.appareil) {
    final fichiers = await ref.read(gestionFichiersProvider).choisir();
    return fichiers.isEmpty ? null : (fichiers: fichiers, idsDrive: const <int>[]);
  }
  final choisis = await choisirDansDrive(context, nombreMax: nombreMax);
  if (choisis.isEmpty) return null;
  final copies = <File>[];
  for (final document in choisis.where((d) => !d.parReference)) {
    final resultat = await ref.read(depotDriveProvider).copie(document);
    if (resultat case Succes(:final donnee)) copies.add(donnee);
  }
  return (fichiers: copies, idsDrive: [for (final d in choisis) ?d.idDocument]);
}

class _EcranDrive extends ConsumerStatefulWidget {
  const _EcranDrive({required this.nombreMax});

  final int nombreMax;

  @override
  ConsumerState<_EcranDrive> createState() => _EcranDriveState();
}

class _EcranDriveState extends ConsumerState<_EcranDrive> {
  final _recherche = TextEditingController();
  SourceDrive? _source;
  final _choisis = <String, DocumentDrive>{};

  @override
  void initState() {
    super.initState();
    _recherche.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  void _basculer(DocumentDrive document) {
    setState(() {
      if (_choisis.remove(document.cle) != null) return;
      // Un seul document accepté : le nouveau remplace l'ancien.
      if (widget.nombreMax == 1) _choisis.clear();
      if (_choisis.length < widget.nombreMax) _choisis[document.cle] = document;
    });
  }

  @override
  Widget build(BuildContext context) {
    final documents = ref.watch(documentsDriveProvider);
    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      appBar: AppBar(
        backgroundColor: CouleursCnx.surface,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(tooltip: 'Fermer', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
        title: const Text('Mon Drive CNX LINK', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _recherche,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Rechercher un document',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFF3F4F6),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final source in [null, ...SourceDrive.values])
                  ElementDefilant(
                    constructeur: (reveler) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(source?.libelle ?? 'Tous'),
                        selected: _source == source,
                        showCheckmark: false,
                        onSelected: (_) {
                          reveler();
                          setState(() => _source = source);
                        },
                        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _source == source ? Colors.white : CouleursCnx.texte),
                        selectedColor: CouleursCnx.texte,
                        backgroundColor: CouleursCnx.surface,
                        side: BorderSide(color: _source == source ? CouleursCnx.texte : CouleursCnx.bordure),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: CouleursCnx.bordure),
          Expanded(
            child: AffichageAsynchrone(
              valeur: documents,
              surReessai: () => ref.invalidate(documentsDriveProvider),
              contenu: (tous) {
                final recherche = _recherche.text.trim().toLowerCase();
                final visibles = tous
                    .where((d) => (_source == null || d.source == _source) && (recherche.isEmpty || '${d.nom} ${d.origine ?? ''}'.toLowerCase().contains(recherche)))
                    .toList();
                if (visibles.isEmpty) {
                  return AffichageVide(
                    icone: Icons.folder_off_outlined,
                    titre: tous.isEmpty ? 'Votre Drive est vide' : 'Aucun document',
                    texte: tous.isEmpty ? "Aucun document n'est encore disponible pour votre compte." : 'Aucun document ne correspond à cette recherche.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: visibles.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, indent: 72, color: Color(0xFFF0F1F3)),
                  itemBuilder: (context, index) {
                    final d = visibles[index];
                    final choisi = _choisis.containsKey(d.cle);
                    final details = [
                      d.source.libelle,
                      ?d.origine,
                      if (d.date != null) FormatCnx.date(d.date),
                      if (d.taille != null) _taille(d.taille!),
                    ].join(' · ');
                    return ListTile(
                      onTap: () => _basculer(d),
                      leading: _IconeFichier(d.extension),
                      title: Text(d.nom, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                      subtitle: Text(details, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                      trailing: Icon(
                        choisi ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: choisi ? CouleursCnx.primaire : const Color(0xFFC4C9D0),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _choisis.isEmpty ? null : () => Navigator.of(context).pop(_choisis.values.toList()),
            style: FilledButton.styleFrom(
              backgroundColor: CouleursCnx.primaire,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(_choisis.isEmpty ? 'Choisissez un document' : 'Joindre (${_choisis.length})'),
          ),
        ),
      ),
    );
  }

  static String _taille(int octets) => octets >= 1024 * 1024
      ? '${(octets / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} Mo'
      : '${(octets / 1024).ceil()} Ko';
}

// Pastille du type de fichier : PDF rouge, Word bleu, Excel vert, image, autre.
class _IconeFichier extends StatelessWidget {
  const _IconeFichier(this.extension);

  final String extension;

  @override
  Widget build(BuildContext context) {
    final (icone, couleur) = switch (extension) {
      'pdf' => (Icons.picture_as_pdf_rounded, const Color(0xFFD93025)),
      'doc' || 'docx' || 'odt' || 'rtf' || 'txt' => (Icons.description_rounded, const Color(0xFF2B579A)),
      'xls' || 'xlsx' || 'csv' || 'ods' => (Icons.table_chart_rounded, const Color(0xFF217346)),
      'ppt' || 'pptx' || 'odp' => (Icons.slideshow_rounded, const Color(0xFFD24726)),
      'png' || 'jpg' || 'jpeg' || 'gif' || 'webp' || 'svg' => (Icons.image_rounded, const Color(0xFF7C3AED)),
      'mp4' || 'mov' || 'avi' || 'webm' => (Icons.movie_rounded, const Color(0xFF0E7490)),
      _ => (Icons.insert_drive_file_rounded, CouleursCnx.texteSecondaire),
    };
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: couleur.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
      child: Icon(icone, color: couleur, size: 22),
    );
  }
}
