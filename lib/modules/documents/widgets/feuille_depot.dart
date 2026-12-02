import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/messages.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/fichiers/drive.dart';
import '../../../noyau/theme/couleurs.dart';
import '../../pipeline/depot_pipeline.dart';
import 'apparence_document.dart';

// Dépôt dans une opportunité, une offre ou un projet ouvert, comme le site et
// la fiche projet : les fichiers passent d'abord par le Drive CNX LINK (choisis,
// ou importés du téléphone dans le Drive), puis sont rattachés à la rubrique
// « Documents » par leur id (POST /projects/{id}/documents). Une ancienne pièce
// sans id est copiée puis envoyée comme fichier. Vrai si quelque chose a été déposé.
Future<bool> ouvrirDepotDocuments(
  BuildContext context, {
  required int idElement,
  required String nomElement,
}) async {
  final depose = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FeuilleDepot(idElement: idElement, nomElement: nomElement),
  );
  return depose ?? false;
}

class _FeuilleDepot extends ConsumerStatefulWidget {
  const _FeuilleDepot({required this.idElement, required this.nomElement});

  final int idElement;
  final String nomElement;

  @override
  ConsumerState<_FeuilleDepot> createState() => _FeuilleDepotState();
}

class _FeuilleDepotState extends ConsumerState<_FeuilleDepot> {
  static const _nombreMax = 10;

  final List<DocumentDrive> _choisis = [];
  bool _envoi = false;

  Future<void> _choisir() async {
    final choisis = await choisirDansDrive(context, nombreMax: _nombreMax - _choisis.length);
    if (!mounted || choisis.isEmpty) return;
    setState(() {
      for (final document in choisis) {
        if (!_choisis.any((d) => d.cle == document.cle)) _choisis.add(document);
      }
    });
  }

  Future<void> _deposer() async {
    setState(() => _envoi = true);
    final copies = <File>[];
    for (final document in _choisis.where((d) => !d.parReference)) {
      final copie = await ref.read(depotDriveProvider).copie(document);
      if (copie case Succes(:final donnee)) copies.add(donnee);
    }
    final resultat = await ref
        .read(depotPipelineProvider)
        .deposerDocuments(
          widget.idElement,
          copies,
          idsDrive: [for (final d in _choisis) ?d.idDocument],
        );
    if (!mounted) return;
    setState(() => _envoi = false);
    switch (resultat) {
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
      case Succes():
        final nombre = _choisis.length;
        afficherMessage(
          context,
          nombre > 1 ? '$nombre documents déposés.' : '« ${_choisis.first.nom} » déposé.',
        );
        Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final complet = _choisis.length >= _nombreMax;
    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Déposer des documents',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'dans ${widget.nomElement} › Documents',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Fermer',
                onPressed: _envoi ? null : () => Navigator.pop(context, false),
                style: IconButton.styleFrom(backgroundColor: const Color(0xFFF4F6F5)),
                icon: const Icon(Icons.close_rounded, size: 20, color: CouleursCnx.texte),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ZoneChoix(surAppui: _envoi || complet ? null : _choisir),
          if (_choisis.isNotEmpty) ...[
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.3),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _choisis.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _LigneChoisi(
                  document: _choisis[i],
                  surRetrait: _envoi ? null : () => setState(() => _choisis.removeAt(i)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: CouleursCnx.texteSecondaire),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Un fichier du téléphone est d’abord importé dans votre Drive, puis rangé '
                  'dans « Documents » du projet, comme sur le site.',
                  style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _choisis.isEmpty || _envoi ? null : _deposer,
              style: FilledButton.styleFrom(
                backgroundColor: CouleursCnx.primaire,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              child: _envoi
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Text(_choisis.isEmpty ? 'Déposer' : 'Déposer (${_choisis.length})'),
            ),
          ),
        ],
      ),
    );
  }
}

// Zone en pointillés : ouvre le Drive, où l'on choisit ou importe des fichiers.
class _ZoneChoix extends StatelessWidget {
  const _ZoneChoix({required this.surAppui});

  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF3FAF6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF9FD3B6), width: 2),
      ),
      child: InkWell(
        onTap: surAppui,
        borderRadius: BorderRadius.circular(20),
        child: const SizedBox(
          height: 120,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: CouleursCnx.primaireClair,
                child: Icon(Icons.upload_rounded, color: CouleursCnx.primaire),
              ),
              SizedBox(height: 8),
              Text(
                'Choisir des fichiers',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: CouleursCnx.primaire,
                ),
              ),
              Text(
                'dans votre Drive ou depuis le téléphone',
                style: TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LigneChoisi extends StatelessWidget {
  const _LigneChoisi({required this.document, required this.surRetrait});

  final DocumentDrive document;
  final VoidCallback? surRetrait;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (document.taille != null && document.taille! > 0) tailleDocument(document.taille!),
      if (document.extension.isNotEmpty) document.extension.toUpperCase(),
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.insert_drive_file_outlined, color: CouleursCnx.texteSecondaire),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.nom,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Retirer ${document.nom}',
            onPressed: surRetrait,
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}
