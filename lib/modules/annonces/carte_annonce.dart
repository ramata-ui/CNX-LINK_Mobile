import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/messages.dart';
import '../../composants/pastille_statut.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_annonces.dart';
import 'modeles_annonces.dart';
import 'regles_annonces.dart';

// Carte d'une annonce dans le fil, comme la maquette : auteur et date, statut,
// titre, « Cliquez pour lire l'annonce », média, puis J'aime et l'accès aux commentaires.
class CarteAnnonce extends StatelessWidget {
  const CarteAnnonce({
    super.key,
    required this.annonce,
    required this.idUtilisateur,
    required this.droits,
    required this.surOuverture,
    required this.surCommentaires,
  });

  final Annonce annonce;
  final int idUtilisateur;
  final DroitsAnnonces droits;
  final VoidCallback? surOuverture;
  final VoidCallback? surCommentaires;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CouleursCnx.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFEDEFF2)),
      ),
      child: InkWell(
        onTap: surOuverture,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: EnteteAnnonce(annonce: annonce),
            ),
            if (annonce.titre.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  annonce.titre,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            if (surOuverture != null)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Row(
                  children: [
                    Text(
                      "Cliquez pour lire l'annonce",
                      style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF4B5563)),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(height: 180, child: MediaAnnonce(annonce: annonce, apercu: true)),
            if (annonce.estPubliee)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    BarreReactions(
                      idAnnonce: annonce.id,
                      idUtilisateur: idUtilisateur,
                      peutReagir: droits.reagir,
                    ),
                    if (droits.voirCommentaires) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: _BoutonCommentaires(
                          idAnnonce: annonce.id,
                          surAppui: surCommentaires,
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

// Auteur, date, mise en avant et statut.
class EnteteAnnonce extends StatelessWidget {
  const EnteteAnnonce({super.key, required this.annonce, this.dateLongue = false});

  final Annonce annonce;
  final bool dateLongue;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = couleursStatutAnnonce(annonce.statut);
    final date = annonce.creeLe;
    return Row(
      children: [
        AvatarPersonne(personne: annonce.auteur),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                annonce.auteur?.nom ?? 'Auteur inconnu',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              if (date != null)
                Text(
                  dateLongue
                      ? '${FormatCnx.dateLongue(date)} à ${FormatCnx.heure(date)}'
                      : FormatCnx.date(date),
                  style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                ),
            ],
          ),
        ),
        if (annonce.miseEnAvant) ...[
          const Tooltip(
            message: 'Mise en avant',
            child: Icon(Icons.star_rounded, size: 20, color: Color(0xFFB4531F)),
          ),
          const SizedBox(width: 6),
        ],
        PastilleStatut(libelle: annonce.statut, fond: fond, texte: texte),
      ],
    );
  }
}

class AvatarPersonne extends StatelessWidget {
  const AvatarPersonne({super.key, required this.personne, this.taille = 36});

  final PersonneAnnonce? personne;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final nom = personne?.nom ?? '?';
    final photo = personne?.photo;
    return CircleAvatar(
      radius: taille / 2,
      backgroundColor: CouleursCnx.fondAvatar,
      foregroundImage: photo == null ? null : NetworkImage(photo),
      onForegroundImageError: photo == null ? null : (_, _) {},
      child: Text(
        FormatCnx.initiales(nom),
        style: TextStyle(
          fontSize: taille * 0.33,
          fontWeight: FontWeight.w700,
          color: CouleursCnx.texteAvatar,
        ),
      ),
    );
  }
}

// Image de l'annonce, ou vidéo représentée par sa vignette et un bouton lecture.
// Dans le fil (apercu), une annonce sans média affiche l'image par défaut du stockage.
class MediaAnnonce extends StatelessWidget {
  const MediaAnnonce({super.key, required this.annonce, this.apercu = false, this.surLecture});

  final Annonce annonce;
  final bool apercu;
  final VoidCallback? surLecture;

  @override
  Widget build(BuildContext context) {
    const repli = ColoredBox(
      color: Color(0xFFEEF2F1),
      child: Center(child: Icon(Icons.campaign_outlined, size: 40, color: Color(0xFF9CA3AF))),
    );
    Widget image(String url, BoxFit ajustement) => Image.network(
      url,
      fit: ajustement,
      width: double.infinity,
      errorBuilder: (_, _, _) => repli,
      loadingBuilder: (_, enfant, progression) =>
          progression == null ? enfant : const ColoredBox(color: Color(0xFFEEF2F1)),
    );

    if (annonce.estVideo) {
      final vignette = annonce.urlVignette;
      return GestureDetector(
        onTap: surLecture,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (vignette != null)
              image(vignette, BoxFit.cover)
            else
              const ColoredBox(
                color: Color(0xFFEEF2F1),
                child: Center(
                  child: Icon(Icons.videocam_outlined, size: 40, color: Color(0xFF9CA3AF)),
                ),
              ),
            Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: Color(0x99000000), shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
              ),
            ),
          ],
        ),
      );
    }
    final url = annonce.urlMedia ?? (apercu ? urlFichierAnnonce('default.jpg') : null);
    if (url == null) return const SizedBox.shrink();
    return image(url, apercu ? BoxFit.cover : BoxFit.contain);
  }
}

// « J'aime » et « Je n'aime pas » : une seule réaction par personne ; la reposer
// la retire, choisir l'autre la remplace (le serveur ne l'impose pas, on retire d'abord les siennes).
class BarreReactions extends ConsumerStatefulWidget {
  const BarreReactions({
    super.key,
    required this.idAnnonce,
    required this.idUtilisateur,
    required this.peutReagir,
  });

  final int idAnnonce;
  final int idUtilisateur;
  final bool peutReagir;

  @override
  ConsumerState<BarreReactions> createState() => _BarreReactionsState();
}

class _BarreReactionsState extends ConsumerState<BarreReactions> {
  SensReaction? _enCours;

  Future<void> _reagir(ResumeReactions resume, SensReaction sens) async {
    setState(() => _enCours = sens);
    final depot = ref.read(depotAnnoncesProvider);
    Resultat<void>? echec;
    for (final emoji in resume.mesEmojis) {
      final resultat = await depot.basculerReaction(widget.idAnnonce, emoji);
      if (resultat is Echec) echec = resultat;
    }
    if (echec == null && resume.monSens != sens) {
      final resultat = await depot.basculerReaction(widget.idAnnonce, sens.emoji);
      if (resultat is Echec) echec = resultat;
    }
    ref.invalidate(reactionsAnnonceProvider(widget.idAnnonce));
    if (!mounted) return;
    setState(() => _enCours = null);
    if (echec != null) {
      afficherMessage(
        context,
        "Votre réaction n'a pas pu être enregistrée. Réessayez dans un instant.",
        erreur: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reactions = ref.watch(reactionsAnnonceProvider(widget.idAnnonce));
    final resume = resumerReactions(reactions.value ?? const [], widget.idUtilisateur);
    final pret = reactions.hasValue && _enCours == null && widget.peutReagir;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, sens) in SensReaction.values.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          _BoutonReaction(
            sens: sens,
            nombre: resume.compteurs[sens]!,
            actif: resume.monSens == sens,
            enCours: _enCours == sens,
            surAppui: pret ? () => _reagir(resume, sens) : null,
          ),
        ],
      ],
    );
  }
}

class _BoutonReaction extends StatelessWidget {
  const _BoutonReaction({
    required this.sens,
    required this.nombre,
    required this.actif,
    required this.enCours,
    required this.surAppui,
  });

  final SensReaction sens;
  final int nombre;
  final bool actif;
  final bool enCours;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final couleur = actif
        ? (sens == SensReaction.aime ? CouleursCnx.primaire : CouleursCnx.erreur)
        : const Color(0xFF374151);
    final icone = switch ((sens, actif)) {
      (SensReaction.aime, true) => Icons.thumb_up_alt_rounded,
      (SensReaction.aime, false) => Icons.thumb_up_alt_outlined,
      (SensReaction.aimePas, true) => Icons.thumb_down_alt_rounded,
      (SensReaction.aimePas, false) => Icons.thumb_down_alt_outlined,
    };
    return Tooltip(
      message: actif ? 'Retirer « ${sens.libelle} »' : sens.libelle,
      child: Material(
        color: actif ? couleur.withValues(alpha: 0.08) : CouleursCnx.surface,
        shape: StadiumBorder(
          side: BorderSide(color: actif ? couleur.withValues(alpha: 0.4) : const Color(0xFFE5E7EB)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: surAppui,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: nombre > 0 ? 12 : 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (enCours)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: couleur),
                    )
                  else
                    Icon(icone, size: 18, color: couleur),
                  if (nombre > 0) ...[
                    const SizedBox(width: 6),
                    Text(
                      '$nombre',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: couleur),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// « Écrire un commentaire… » avec le nombre de commentaires ; ouvre la fiche sur les commentaires.
class _BoutonCommentaires extends ConsumerWidget {
  const _BoutonCommentaires({required this.idAnnonce, required this.surAppui});

  final int idAnnonce;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nombre = ref.watch(commentairesAnnonceProvider(idAnnonce)).value?.length ?? 0;
    return Material(
      color: CouleursCnx.primaireClair,
      shape: const StadiumBorder(side: BorderSide(color: Color(0xFFCFE9DC))),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: surAppui,
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Color(0xFF374151)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  nombre > 0 ? 'Écrire un commentaire · $nombre' : 'Écrire un commentaire…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF374151),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
