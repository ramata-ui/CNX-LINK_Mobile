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

// Carte d'une annonce dans le fil (maquette « 18 · Annonces », style fil
// d'actualité) : grande carte blanche ombrée, auteur et date avec la flèche
// d'ouverture, titre, média arrondi (« Mise en avant » posé dessus), puis les
// pilules J'aime, Je n'aime pas et commentaires. Toucher la carte ouvre l'annonce.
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
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(color: Color(0x14111928), blurRadius: 30, offset: Offset(0, 10)),
        ],
      ),
      child: Material(
        color: CouleursCnx.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          onTap: surOuverture,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EnteteAnnonce(annonce: annonce, surOuverture: surOuverture),
                if (annonce.titre.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
                    child: Text(
                      annonce.titre,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    children: [
                      MediaAnnonce(annonce: annonce, apercu: true),
                      if (annonce.miseEnAvant)
                        const Positioned(left: 12, top: 12, child: _BadgeMiseEnAvant()),
                    ],
                  ),
                ),
                if (annonce.estPubliee)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        BarreReactions(
                          idAnnonce: annonce.id,
                          idUtilisateur: idUtilisateur,
                          peutReagir: droits.reagir,
                        ),
                        if (droits.voirCommentaires) ...[
                          const SizedBox(width: 8),
                          _BoutonCommentaires(idAnnonce: annonce.id, surAppui: surCommentaires),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeMiseEnAvant extends StatelessWidget {
  const _BadgeMiseEnAvant();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(13),
      ),
      alignment: Alignment.center,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 15, color: Color(0xFFB4531F)),
          SizedBox(width: 4),
          Text(
            'Mise en avant',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F5B36)),
          ),
        ],
      ),
    );
  }
}

// Auteur, date, puis le statut s'il n'est pas « Publié » et, dans le fil, la
// flèche ronde d'ouverture.
class EnteteAnnonce extends StatelessWidget {
  const EnteteAnnonce({
    super.key,
    required this.annonce,
    this.dateLongue = false,
    this.surOuverture,
  });

  final Annonce annonce;
  final bool dateLongue;
  final VoidCallback? surOuverture;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = couleursStatutAnnonce(annonce.statut);
    final date = annonce.creeLe;
    return Row(
      children: [
        AvatarPersonne(personne: annonce.auteur, taille: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                annonce.auteur?.nom ?? 'Auteur inconnu',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              if (date != null)
                Text(
                  [
                    dateLongue
                        ? '${FormatCnx.dateLongue(date)} à ${FormatCnx.heure(date)}'
                        : FormatCnx.date(date),
                    if (dateLongue && annonce.anciennete != null) annonce.anciennete!,
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
                ),
            ],
          ),
        ),
        if (!annonce.estPubliee || dateLongue)
          PastilleStatut(libelle: annonce.statut, fond: fond, texte: texte),
        if (surOuverture != null) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: "Ouvrir l'annonce",
            child: Material(
              shape: const CircleBorder(side: BorderSide(color: Color(0xFFE4E6EB))),
              color: Colors.white,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: surOuverture,
                child: const SizedBox.square(
                  dimension: 38,
                  child: Icon(Icons.north_east_rounded, size: 18, color: CouleursCnx.texte),
                ),
              ),
            ),
          ),
        ],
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
// L'image est montrée entière, à sa proportion (jamais coupée), jusqu'à
// `hauteurMax` ; plus haute, elle est réduite avec un fond gris sur les côtés.
// Dans le fil (apercu), une annonce sans média affiche l'image par défaut du stockage.
class MediaAnnonce extends StatelessWidget {
  const MediaAnnonce({
    super.key,
    required this.annonce,
    this.apercu = false,
    this.surLecture,
    this.hauteurMax = 420,
  });

  final Annonce annonce;
  final bool apercu;
  final VoidCallback? surLecture;
  final double hauteurMax;

  static const _fond = Color(0xFFEEF2F1);

  @override
  Widget build(BuildContext context) {
    const repli = SizedBox(
      height: 180,
      child: ColoredBox(
        color: _fond,
        child: Center(child: Icon(Icons.campaign_outlined, size: 40, color: Color(0xFF9CA3AF))),
      ),
    );
    Widget image(String url, BoxFit ajustement) => Image.network(
      url,
      fit: ajustement,
      width: double.infinity,
      errorBuilder: (_, _, _) => repli,
      // Pendant le chargement, une place grise évite que la carte saute.
      loadingBuilder: (_, enfant, progression) => progression == null
          ? enfant
          : const SizedBox(height: 180, child: ColoredBox(color: _fond)),
    );

    if (annonce.estVideo) {
      final vignette = annonce.urlVignette;
      return GestureDetector(
        onTap: surLecture,
        child: AspectRatio(
          aspectRatio: 16 / 9,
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
        ),
      );
    }
    final media = annonce.urlMedia;
    if (media != null) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: hauteurMax),
        child: ColoredBox(color: _fond, child: image(media, BoxFit.contain)),
      );
    }
    // Image par défaut du fil : un simple fond, coupé sans importance.
    if (!apercu) return const SizedBox.shrink();
    return SizedBox(height: 180, child: image(urlFichierAnnonce('default.jpg'), BoxFit.cover));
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
            constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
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

// Pilule 💬 comme les réactions, avec le nombre de commentaires s'il y en a ;
// ouvre la fiche sur les commentaires.
class _BoutonCommentaires extends ConsumerWidget {
  const _BoutonCommentaires({required this.idAnnonce, required this.surAppui});

  final int idAnnonce;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nombre = ref.watch(commentairesAnnonceProvider(idAnnonce)).value?.length ?? 0;
    return Tooltip(
      message: nombre > 0 ? 'Commentaires ($nombre)' : 'Commentaires',
      child: Material(
        color: CouleursCnx.surface,
        shape: const StadiumBorder(side: BorderSide(color: Color(0xFFE5E7EB))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: surAppui,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: nombre > 0 ? 12 : 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: CouleursCnx.texte),
                  if (nombre > 0) ...[
                    const SizedBox(width: 6),
                    Text(
                      '$nombre',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: CouleursCnx.texte,
                      ),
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
