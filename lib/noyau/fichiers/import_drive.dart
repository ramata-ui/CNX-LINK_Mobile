import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/messages.dart';
import '../api/resultat.dart';
import '../theme/couleurs.dart';
import 'classement_document.dart';
import 'drive.dart';
import 'gestion_fichiers.dart';

// « Importer » du Drive, comme le site web (selecteur-drive, import-drive) : un
// fichier du téléphone n'est jamais joint directement. On choisit où le ranger
// dans le Drive et on le classe ; il y est déposé, puis revient sélectionné dans
// la fenêtre « Joindre un fichier » pour être joint par son id.
Future<List<DocumentDrive>> importerDansDrive(
  BuildContext context, {
  required String module,
  int nombreMax = 10,
}) async =>
    await Navigator.of(context).push<List<DocumentDrive>>(
      MaterialPageRoute(
        builder: (_) => _EcranImport(module: module, nombreMax: nombreMax),
      ),
    ) ??
    const [];

final _dossiersDriveProvider = FutureProvider.autoDispose<List<({int id, String nom})>>((
  ref,
) async {
  return (await ref.read(depotDriveProvider).dossiers()).deballer();
});

class _EcranImport extends ConsumerStatefulWidget {
  const _EcranImport({required this.module, required this.nombreMax});

  final String module;
  final int nombreMax;

  @override
  ConsumerState<_EcranImport> createState() => _EcranImportState();
}

class _EcranImportState extends ConsumerState<_EcranImport> {
  // null : « Mon espace (racine) ».
  int? _idDossier;
  ClassementDocument? _classement;
  final _fichiers = <File>[];
  bool _envoi = false;

  bool get _pret => _fichiers.isNotEmpty && _classement != null && !_envoi;

  Future<void> _classer() async {
    final classement = await choisirClassement(
      context,
      nomFichier: _fichiers.isEmpty ? 'Fichiers à importer' : _fichiers.map(_nom).join(', '),
      module: widget.module,
      libelleBouton: 'Valider le classement',
      initial: _classement,
    );
    if (classement != null && mounted) setState(() => _classement = classement);
  }

  Future<void> _ajouterFichiers() async {
    final choisis = await ref.read(gestionFichiersProvider).choisir();
    if (choisis.isEmpty || !mounted) return;
    setState(() {
      for (final fichier in choisis) {
        // Même fichier déjà dans la liste : pas d'envoi en double.
        if (_fichiers.any((f) => f.path == fichier.path)) continue;
        if (widget.nombreMax == 1) _fichiers.clear();
        _fichiers.add(fichier);
      }
    });
  }

  Future<void> _deposer() async {
    if (!_pret) return;
    setState(() => _envoi = true);
    final depot = ref.read(depotDriveProvider);
    final ajoutes = <DocumentDrive>[];
    final deposes = <File>[];
    final repris = <String>[];
    final echecs = <String>[];
    for (final fichier in List.of(_fichiers)) {
      final resultat = await depot.deposer(fichier, _classement, idDossier: _idDossier);
      switch (resultat) {
        case Succes(:final donnee):
          ajoutes.add(donnee.document);
          deposes.add(fichier);
          if (donnee.repris) repris.add(donnee.document.nom);
        case Echec(:final erreur):
          echecs.add('${_nom(fichier)} : ${erreur.message}');
      }
    }
    if (!mounted) return;
    setState(() => _envoi = false);
    if (echecs.isNotEmpty) {
      afficherMessage(context, echecs.join('\n'), erreur: true);
      // Les fichiers déposés quittent la liste ; ceux en échec restent pour réessayer.
      setState(() => _fichiers.removeWhere(deposes.contains));
      if (ajoutes.isEmpty) return;
    } else if (repris.isNotEmpty) {
      afficherMessage(
        context,
        repris.length == 1
            ? '« ${repris.first} » était déjà dans votre Drive : il est repris.'
            : '${repris.length} fichiers étaient déjà dans votre Drive : ils sont repris.',
      );
    } else {
      afficherMessage(
        context,
        ajoutes.length == 1
            ? '« ${ajoutes.first.nom} » ajouté au Drive.'
            : '${ajoutes.length} fichiers ajoutés au Drive.',
      );
    }
    ref.invalidate(documentsDriveProvider);
    Navigator.of(context).pop(ajoutes);
  }

  static String _nom(File fichier) => fichier.uri.pathSegments.last;

  @override
  Widget build(BuildContext context) {
    final dossiers = ref.watch(_dossiersDriveProvider).value ?? const [];
    final classement = _classement;

    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      appBar: AppBar(
        backgroundColor: CouleursCnx.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text('Importer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Text(
            'Choisissez où ranger le fichier et classez-le : il est ajouté à votre Drive, puis joint.',
            style: TextStyle(color: CouleursCnx.texteSecondaire, fontSize: 13.5),
          ),
          const SizedBox(height: 16),
          _Etape(
            numero: 1,
            titre: 'Emplacement dans le Drive',
            fait: true,
            enfant: DropdownButtonFormField<int?>(
              initialValue: _idDossier,
              isExpanded: true,
              borderRadius: BorderRadius.circular(12),
              items: [
                const DropdownMenuItem<int?>(child: Text('Mon espace (racine)')),
                for (final dossier in dossiers)
                  DropdownMenuItem<int?>(
                    value: dossier.id,
                    child: Text('Dossier « ${dossier.nom} »', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _envoi ? null : (id) => setState(() => _idDossier = id),
            ),
          ),
          const SizedBox(height: 12),
          _Etape(
            numero: 2,
            titre: 'Classement',
            fait: classement != null,
            enfant: OutlinedButton.icon(
              onPressed: _envoi ? null : _classer,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                alignment: Alignment.centerLeft,
                side: const BorderSide(color: CouleursCnx.bordure),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                foregroundColor: CouleursCnx.texte,
              ),
              icon: Icon(
                classement == null ? Icons.category_outlined : Icons.edit_outlined,
                size: 18,
              ),
              label: Text(
                classement == null
                    ? 'Choisir la catégorie et le type'
                    : (classement.resume.isEmpty ? 'Classement choisi' : classement.resume),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _Etape(
            numero: 3,
            titre: widget.nombreMax == 1 ? 'Fichier' : 'Fichiers',
            fait: _fichiers.isNotEmpty,
            enfant: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final fichier in _fichiers)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                    decoration: BoxDecoration(
                      color: CouleursCnx.fondEcran,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: CouleursCnx.bordure),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.insert_drive_file_outlined,
                          size: 20,
                          color: CouleursCnx.texteSecondaire,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _nom(fichier),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Retirer',
                          onPressed: _envoi
                              ? null
                              : () => setState(() => _fichiers.remove(fichier)),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: CouleursCnx.erreur,
                          ),
                        ),
                      ],
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: _envoi ? null : _ajouterFichiers,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    side: const BorderSide(color: CouleursCnx.primaireVif),
                    foregroundColor: CouleursCnx.primaire,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.phone_android_rounded, size: 18),
                  label: Text(
                    _fichiers.isEmpty
                        ? 'Choisir sur le téléphone'
                        : widget.nombreMax == 1
                        ? 'Changer de fichier'
                        : 'Ajouter un autre fichier',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _pret ? _deposer : null,
            style: FilledButton.styleFrom(
              backgroundColor: CouleursCnx.primaire,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: _envoi
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(
              classement == null && _fichiers.isNotEmpty
                  ? "Choisissez d'abord le classement"
                  : _fichiers.isEmpty
                  ? 'Ajouter au Drive'
                  : 'Ajouter au Drive (${_fichiers.length})',
            ),
          ),
        ),
      ),
    );
  }
}

// Étape numérotée de l'import, pastille verte une fois remplie.
class _Etape extends StatelessWidget {
  const _Etape({
    required this.numero,
    required this.titre,
    required this.fait,
    required this.enfant,
  });

  final int numero;
  final String titre;
  final bool fait;
  final Widget enfant;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CouleursCnx.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: fait ? CouleursCnx.primaire : CouleursCnx.fondBoutonRond,
                  shape: BoxShape.circle,
                ),
                child: fait
                    ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                    : Text(
                        '$numero',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: CouleursCnx.texteCorps,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Text(titre, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          enfant,
        ],
      ),
    );
  }
}
