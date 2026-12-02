import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../composants/messages.dart';
import '../../../composants/recadrage_photo.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/session/utilisateur.dart';
import '../../../noyau/session/utilisateur_connecte.dart';
import '../../../noyau/theme/couleurs.dart';
import '../depot_profil.dart';
import '../modeles_profil.dart';
import 'ecran_camera_profil.dart';

enum _Source { camera, galerie }

// Change la photo de profil sans passer par « Mes informations » : caméra ou
// galerie, aperçu recadré en rond, puis envoi direct (même POST /users/{id} que
// le formulaire, avec les informations actuelles inchangées).
Future<void> changerPhotoProfil(BuildContext context, WidgetRef ref, Utilisateur u) async {
  final source = await showModalBottomSheet<_Source>(
    context: context,
    backgroundColor: CouleursCnx.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const _FeuilleSource(),
  );
  if (source == null || !context.mounted) return;
  final photo = source == _Source.camera
      ? await _depuisCamera(context)
      : await _depuisGalerie(context);
  if (photo == null || !context.mounted) return;

  afficherMessage(context, 'Envoi de la photo…');
  final resultat = await ref
      .read(depotProfilProvider)
      .modifierProfil(
        u.id,
        ValeursProfil.de(u),
        photo: photo,
        aUneEntreprise: u.entreprise != null,
      );
  if (!context.mounted) return;
  switch (resultat) {
    case Succes():
      await ref.read(utilisateurConnecteProvider.notifier).recharger();
      if (context.mounted) afficherMessage(context, 'Photo de profil mise à jour.');
    case Echec(:final erreur):
      afficherMessage(context, erreur.message, erreur: true);
  }
}

// « Reprendre » sur l'aperçu rouvre la caméra ; fermer la caméra abandonne.
Future<File?> _depuisCamera(BuildContext context) async {
  while (true) {
    if (!context.mounted) return null;
    final prise = await prendrePhotoProfil(context);
    if (prise == null || !context.mounted) return null;
    final retenue = await recadrerPhoto(
      context,
      prise,
      titre: 'Aperçu',
      annuler: 'Reprendre',
      valider: 'Utiliser cette photo',
    );
    if (retenue != null) return retenue;
  }
}

Future<File?> _depuisGalerie(BuildContext context) async {
  final choisis = await FilePicker.pickFiles(type: FileType.image);
  final chemin = choisis.isEmpty ? null : choisis.first.path;
  if (chemin == null || !context.mounted) return null;
  return recadrerPhoto(context, File(chemin), valider: 'Utiliser cette photo');
}

class _FeuilleSource extends StatelessWidget {
  const _FeuilleSource();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Photo de profil',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Elle apparaît dans vos échanges, requêtes et rendez-vous.',
              style: TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
            ),
            const SizedBox(height: 16),
            const _Option(
              icone: Icons.photo_camera_outlined,
              titre: 'Prendre une photo',
              sousTitre: 'Avec la caméra du téléphone',
              source: _Source.camera,
            ),
            const SizedBox(height: 10),
            const _Option(
              icone: Icons.photo_library_outlined,
              titre: 'Choisir dans la galerie',
              sousTitre: 'Une image déjà sur le téléphone',
              source: _Source.galerie,
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: CouleursCnx.texteSecondaire,
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text(
                'Annuler',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icone,
    required this.titre,
    required this.sousTitre,
    required this.source,
  });

  final IconData icone;
  final String titre;
  final String sousTitre;
  final _Source source;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F6F5),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).pop(source),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: CouleursCnx.primaireClair,
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, color: CouleursCnx.primaire),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      sousTitre,
                      style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
