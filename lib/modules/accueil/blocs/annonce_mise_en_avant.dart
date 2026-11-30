import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../noyau/navigation/routes.dart';
import '../../../noyau/theme/couleurs.dart';
import '../../annonces/carte_annonce.dart';
import '../../annonces/depot_annonces.dart';
import '../../annonces/modeles_annonces.dart';
import '../../annonces/regles_annonces.dart';
import 'section_tableau.dart';

// « Annonces mises en avant » : une carte par annonce, façon carte d'évènement
// (image en haut, date, titre, auteur, chiffres, puis « Voir l'annonce »).
class AnnoncesMisesEnAvant extends StatelessWidget {
  const AnnoncesMisesEnAvant({super.key, required this.annonces, required this.surLectureVideo});

  final List<Annonce> annonces;
  final ValueChanged<Annonce> surLectureVideo;

  @override
  Widget build(BuildContext context) {
    return SectionTableau(
      titre: 'Annonces mises en avant',
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, annonce) in annonces.indexed) ...[
            if (index > 0) const SizedBox(height: 14),
            _CarteAnnonceMiseEnAvant(annonce: annonce, surLectureVideo: surLectureVideo),
          ],
        ],
      ),
    );
  }
}

class _CarteAnnonceMiseEnAvant extends StatelessWidget {
  const _CarteAnnonceMiseEnAvant({required this.annonce, required this.surLectureVideo});

  final Annonce annonce;
  final ValueChanged<Annonce> surLectureVideo;

  // « Mer. 26 nov. à 09:00 »
  static String _date(DateTime date) {
    final texte = DateFormat("EEE d MMM 'à' HH:mm", 'fr_FR').format(date);
    return texte[0].toUpperCase() + texte.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final media = annonce.urlMedia;
    final date = annonce.creeLe;
    void ouvrir() => context.push(Routes.versDetailAnnonce(annonce.id));

    return Material(
      color: CouleursCnx.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CouleursCnx.bordure),
      ),
      child: InkWell(
        onTap: ouvrir,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MediaAnnonce(
                    annonce: annonce,
                    apercu: true,
                    surLecture: annonce.estVideo && media != null
                        ? () => surLectureVideo(annonce)
                        : null,
                  ),
                  const Positioned(top: 10, left: 10, child: _PastilleMiseEnAvant()),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (date != null)
                    Text(
                      _date(date),
                      style: const TextStyle(fontSize: 13, color: CouleursCnx.texteCorps),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    annonce.titre.isEmpty ? 'Nouvelle annonce' : annonce.titre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  if (annonce.auteur != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Par ${annonce.auteur!.nom}',
                      style: const TextStyle(fontSize: 14, color: CouleursCnx.texteCorps),
                    ),
                  ],
                  _ChiffresAnnonce(idAnnonce: annonce.id),
                  const SizedBox(height: 12),
                  _BoutonsAnnonce(
                    surOuverture: ouvrir,
                    surCommentaires: () =>
                        context.push(Routes.versDetailAnnonce(annonce.id, commentaires: true)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Étiquette blanche posée sur l'image.
class _PastilleMiseEnAvant extends StatelessWidget {
  const _PastilleMiseEnAvant();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: CouleursCnx.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 6)],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 15, color: CouleursCnx.ambre),
          SizedBox(width: 4),
          Text(
            'Mise en avant',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: CouleursCnx.ambre),
          ),
        ],
      ),
    );
  }
}

// « 3 j'aime · 2 commentaires », avec les vraies réactions et commentaires de l'annonce.
class _ChiffresAnnonce extends ConsumerWidget {
  const _ChiffresAnnonce({required this.idAnnonce});

  final int idAnnonce;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reactions = ref.watch(reactionsAnnonceProvider(idAnnonce)).value ?? const [];
    final commentaires = ref.watch(commentairesAnnonceProvider(idAnnonce)).value?.length ?? 0;
    final jaime = resumerReactions(reactions, 0).compteurs[SensReaction.aime]!;
    final morceaux = [
      if (jaime > 0) "$jaime j'aime",
      if (commentaires > 0) '$commentaires commentaire${commentaires > 1 ? 's' : ''}',
    ];
    if (morceaux.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        morceaux.join(' · '),
        style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
      ),
    );
  }
}

// Bouton gris large « Voir l'annonce » et bouton carré pour les commentaires.
class _BoutonsAnnonce extends StatelessWidget {
  const _BoutonsAnnonce({required this.surOuverture, required this.surCommentaires});

  final VoidCallback surOuverture;
  final VoidCallback surCommentaires;

  static const _gris = Color(0xFFE4E6EB);

  @override
  Widget build(BuildContext context) {
    final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    final texte = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600);
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: surOuverture,
            icon: const Icon(Icons.visibility_outlined, size: 18),
            label: const Text("Voir l'annonce"),
            style: FilledButton.styleFrom(
              backgroundColor: _gris,
              foregroundColor: CouleursCnx.texte,
              minimumSize: const Size.fromHeight(40),
              shape: forme,
              textStyle: texte,
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          onPressed: surCommentaires,
          tooltip: 'Commentaires',
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
          style: IconButton.styleFrom(
            backgroundColor: _gris,
            foregroundColor: CouleursCnx.texte,
            minimumSize: const Size(52, 40),
            shape: forme,
          ),
        ),
      ],
    );
  }
}
