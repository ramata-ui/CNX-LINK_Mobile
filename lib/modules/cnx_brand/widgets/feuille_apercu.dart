import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../composants/messages.dart';
import '../../../noyau/api/resultat.dart';
import '../../../noyau/fichiers/gestion_fichiers.dart';
import '../../../noyau/theme/couleurs.dart';
import '../modeles_cnx_brand.dart';
import 'vignette_brand.dart';

// Aperçu d'un document : grande vignette, description complète, puis ouverture
// du fichier avec l'application du téléphone (lecteur PDF, galerie, lecteur vidéo).
class FeuilleApercu extends ConsumerStatefulWidget {
  const FeuilleApercu({super.key, required this.document});

  final DocumentBrand document;

  @override
  ConsumerState<FeuilleApercu> createState() => _FeuilleApercuState();
}

class _FeuilleApercuState extends ConsumerState<FeuilleApercu> {
  bool _ouverture = false;

  Future<void> _ouvrir() async {
    final document = widget.document;
    // Une vidéo est hébergée à part : elle se lit directement, sans tout télécharger.
    final adresse = document.adresse;
    if (document.nature == NatureBrand.video && adresse != null) {
      final lancee = await launchUrl(Uri.parse(adresse), mode: LaunchMode.externalApplication);
      if (!lancee && mounted) {
        afficherMessage(context, "Impossible d'ouvrir cette vidéo.", erreur: true);
      }
      return;
    }
    setState(() => _ouverture = true);
    final resultat = await ref
        .read(gestionFichiersProvider)
        .ouvrir(
          adresses: ['/cnx-brand-assets/${document.id}/download', ?adresse],
          nom: document.nomFichier,
        );
    if (!mounted) return;
    setState(() => _ouverture = false);
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  @override
  Widget build(BuildContext context) {
    final document = widget.document;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, defilement) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: CouleursCnx.bordure,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: ListView(
              controller: defilement,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(aspectRatio: 1.4, child: Vignette(document: document)),
                ),
                const SizedBox(height: 16),
                Text(
                  document.nom,
                  style: const TextStyle(
                    color: CouleursCnx.texte,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (document.categorie != null)
                      BadgeBrand(
                        libelle: document.categorie!.nom,
                        fond: CouleursCnx.primaireClair,
                        texte: CouleursCnx.primaire,
                      ),
                    if (document.extension.isNotEmpty)
                      BadgeBrand(
                        libelle: document.extension.toUpperCase(),
                        fond: CouleursCnx.fondBoutonRond,
                        texte: CouleursCnx.texteCorps,
                      ),
                    Text(
                      [tailleBrand(document.taille), ?document.auteur].join(' · '),
                      style: const TextStyle(color: CouleursCnx.texteSecondaire, fontSize: 12.5),
                    ),
                  ],
                ),
                if (document.description != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    document.description!,
                    style: const TextStyle(
                      color: CouleursCnx.texteCorps,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: CouleursCnx.primaire,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _ouverture ? null : _ouvrir,
                  icon: _ouverture
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Icon(
                          document.nature == NatureBrand.video
                              ? Icons.play_circle_outline_rounded
                              : Icons.open_in_new_rounded,
                        ),
                  label: Text(
                    document.nature == NatureBrand.video ? 'Lire la vidéo' : 'Ouvrir le document',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
