import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../noyau/navigation/routes.dart';
import '../../annonces/carte_annonce.dart';
import '../../annonces/modeles_annonces.dart';
import 'section_tableau.dart';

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
            if (index > 0) const Divider(height: 24),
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

  @override
  Widget build(BuildContext context) {
    final media = annonce.urlMedia;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (annonce.estVideo || media != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 190,
              child: MediaAnnonce(
                annonce: annonce,
                apercu: true,
                surLecture: annonce.estVideo && media != null
                    ? () => surLectureVideo(annonce)
                    : null,
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4E0),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_rounded, size: 15, color: Color(0xFFB4531F)),
                SizedBox(width: 4),
                Text(
                  'Mise en avant',
                  style: TextStyle(
                    color: Color(0xFFB4531F),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          annonce.titre.isEmpty ? 'Nouvelle annonce' : annonce.titre,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        if (annonce.auteur != null) ...[
          const SizedBox(height: 3),
          Text(annonce.auteur!.nom, style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.push(Routes.versDetailAnnonce(annonce.id)),
            child: const Text("Voir l'annonce"),
          ),
        ),
      ],
    );
  }
}
