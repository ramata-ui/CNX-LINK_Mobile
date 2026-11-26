import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/lecteur_video/lecteur_video_integre.dart';
import '../../composants/lecteur_video/lire_video.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/ouverture_liens.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'carte_annonce.dart';
import 'depot_annonces.dart';
import 'modeles_annonces.dart';
import 'regles_annonces.dart';

// Fiche d'une annonce, comme la fiche de lecture du site web : auteur, média,
// titre, texte, pièces jointes, réactions et commentaires (avec réponses).
// La saisie du commentaire reste fixée en bas de l'écran.
class EcranDetailAnnonce extends ConsumerStatefulWidget {
  const EcranDetailAnnonce({super.key, required this.idAnnonce, this.surCommentaires = false});

  final int idAnnonce;

  // Ouverte depuis « Écrire un commentaire » : la fiche défile jusqu'aux commentaires.
  final bool surCommentaires;

  @override
  ConsumerState<EcranDetailAnnonce> createState() => _EcranDetailAnnonceState();
}

class _EcranDetailAnnonceState extends ConsumerState<EcranDetailAnnonce> {
  final _cleCommentaires = GlobalKey();
  final _saisie = TextEditingController();
  final _focus = FocusNode();
  CommentaireAnnonce? _reponseA;
  bool _envoiEnCours = false;
  bool _defilementFait = false;
  String? _cheminEnCours;

  @override
  void dispose() {
    _saisie.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _allerAuxCommentaires() {
    if (_defilementFait || !widget.surCommentaires) return;
    _defilementFait = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cible = _cleCommentaires.currentContext;
      if (cible != null) {
        Scrollable.ensureVisible(
          cible,
          duration: const Duration(milliseconds: 350),
          alignment: 0.05,
        );
      }
    });
  }

  Future<void> _ouvrirPieceJointe(PieceJointeAnnonce piece) async {
    setState(() => _cheminEnCours = piece.chemin);
    final resultat = await ref
        .read(gestionFichiersProvider)
        .ouvrir(adresses: piece.adresses, nom: piece.nom);
    if (!mounted) return;
    setState(() => _cheminEnCours = null);
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  Future<void> _envoyer() async {
    final texte = _saisie.text.trim();
    if (texte.isEmpty || _envoiEnCours) return;
    setState(() => _envoiEnCours = true);
    final resultat = await ref
        .read(depotAnnoncesProvider)
        .commenter(widget.idAnnonce, texte, idParent: _reponseA?.id);
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    switch (resultat) {
      case Succes():
        _saisie.clear();
        setState(() => _reponseA = null);
        _focus.unfocus();
        ref.invalidate(commentairesAnnonceProvider(widget.idAnnonce));
      case Echec(:final erreur):
        // Le texte saisi est gardé pour réessayer.
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  Future<void> _supprimer(CommentaireAnnonce commentaire) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexte) => AlertDialog(
        title: const Text('Supprimer ce commentaire ?'),
        content: const Text('Ses réponses seront supprimées aussi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contexte, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(contexte, true),
            style: TextButton.styleFrom(foregroundColor: CouleursCnx.erreur),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;
    final resultat = await ref
        .read(depotAnnoncesProvider)
        .supprimerCommentaire(widget.idAnnonce, commentaire.id);
    if (!mounted) return;
    if (resultat case Echec(:final erreur)) {
      afficherMessage(context, erreur.message, erreur: true);
      return;
    }
    if (_reponseA?.id == commentaire.id) setState(() => _reponseA = null);
    ref.invalidate(commentairesAnnonceProvider(widget.idAnnonce));
  }

  void _repondre(CommentaireAnnonce commentaire) {
    setState(() => _reponseA = commentaire);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final annonces = ref.watch(annoncesProvider);

    return Scaffold(
      body: Column(
        children: [
          const Entete(titre: 'Annonce', avecRetour: true),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement(forme: FormeSquelette.fiche)
                : AffichageAsynchrone(
                    formeChargement: FormeSquelette.fiche,
                    valeur: annonces,
                    surReessai: () => ref.invalidate(annoncesProvider),
                    contenu: (liste) {
                      final annonce = liste.where((a) => a.id == widget.idAnnonce).firstOrNull;
                      final droits = DroitsAnnonces.de(utilisateur);
                      if (annonce == null || !droits.ouvrir) {
                        return const AffichageVide(
                          icone: Icons.campaign_outlined,
                          titre: 'Annonce introuvable',
                          texte: "Cette annonce n'existe plus ou ne vous est pas destinée.",
                        );
                      }
                      final peutEcrire =
                          annonce.estPubliee && droits.voirCommentaires && droits.commenter;
                      return Column(
                        children: [
                          Expanded(child: _fiche(annonce, utilisateur, droits)),
                          if (peutEcrire) _zoneSaisie(),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _fiche(Annonce annonce, Utilisateur utilisateur, DroitsAnnonces droits) {
    final aMedia = annonce.estVideo || annonce.urlMedia != null;
    final video = annonce.estVideo && annonce.urlMedia != null
        ? Uri.tryParse(annonce.urlMedia!)
        : null;
    final videoHebergee = video != null && estVideoHebergee(video);
    return RefreshIndicator(
      color: CouleursCnx.primaire,
      onRefresh: () async {
        ref.invalidate(reactionsAnnonceProvider(annonce.id));
        ref.invalidate(commentairesAnnonceProvider(annonce.id));
        final _ = await ref.refresh(annoncesProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Container(
            color: CouleursCnx.surface,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: EnteteAnnonce(annonce: annonce, dateLongue: true),
          ),
          if (video != null && !videoHebergee)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
              child: LecteurVideoIntegre(adresse: video),
            )
          else if (aMedia)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                minHeight: 200,
              ),
              child: MediaAnnonce(
                annonce: annonce,
                surLecture: videoHebergee
                    ? () => lireVideo(context, url: annonce.urlMedia!, titre: annonce.titre)
                    : null,
              ),
            ),
          Container(
            color: CouleursCnx.surface,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  annonce.titre.isEmpty ? 'Annonce' : annonce.titre,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.25),
                ),
                if (annonce.contenu.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  HtmlWidget(
                    annonce.contenu,
                    textStyle: const TextStyle(
                      fontSize: 14.5,
                      height: 1.6,
                      color: Color(0xFF354155),
                    ),
                    onTapUrl: (lien) async {
                      await ouvrirLien(GoRouter.of(context), lien);
                      return true;
                    },
                  ),
                ],
                if (annonce.piecesJointes.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const _Intitule('PIÈCES JOINTES'),
                  const SizedBox(height: 8),
                  for (final piece in annonce.piecesJointes)
                    _LignePieceJointe(
                      piece: piece,
                      enCours: _cheminEnCours == piece.chemin,
                      surAppui: droits.telecharger && _cheminEnCours == null
                          ? () => _ouvrirPieceJointe(piece)
                          : null,
                    ),
                ],
                const Divider(height: 32, color: Color(0xFFEEF0F2)),
                if (annonce.estPubliee) ...[
                  BarreReactions(
                    idAnnonce: annonce.id,
                    idUtilisateur: utilisateur.id,
                    peutReagir: droits.reagir,
                  ),
                  if (droits.voirCommentaires) ...[
                    const Divider(height: 32, color: Color(0xFFEEF0F2)),
                    KeyedSubtree(
                      key: _cleCommentaires,
                      child: _commentaires(annonce, utilisateur, droits),
                    ),
                  ],
                ] else
                  const Text(
                    "Réactions et commentaires disponibles une fois l'annonce publiée.",
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF8D97A5)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentaires(Annonce annonce, Utilisateur utilisateur, DroitsAnnonces droits) {
    final commentaires = ref.watch(commentairesAnnonceProvider(annonce.id));
    return commentaires.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Commentaires indisponibles pour le moment.',
            style: TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
          ),
          TextButton(
            onPressed: () => ref.invalidate(commentairesAnnonceProvider(annonce.id)),
            child: const Text('Réessayer'),
          ),
        ],
      ),
      data: (liste) {
        _allerAuxCommentaires();
        final arbre = construireArbre(liste);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Intitule(
              liste.isEmpty
                  ? 'COMMENTAIRES'
                  : '${liste.length} COMMENTAIRE${liste.length > 1 ? 'S' : ''}',
            ),
            const SizedBox(height: 10),
            if (arbre.isEmpty)
              Text(
                droits.commenter
                    ? 'Soyez le premier à réagir à cette annonce.'
                    : 'Les commentaires apparaîtront ici.',
                style: const TextStyle(fontSize: 13.5, color: CouleursCnx.texteSecondaire),
              )
            else
              for (final noeud in arbre)
                _Commentaire(
                  noeud: noeud,
                  profondeur: 0,
                  moi: utilisateur,
                  peutRepondre: droits.commenter,
                  peutSupprimer: droits.supprimerSesCommentaires,
                  surReponse: _repondre,
                  surSuppression: _supprimer,
                ),
          ],
        );
      },
    );
  }

  Widget _zoneSaisie() {
    final reponseA = _reponseA;
    return Material(
      color: CouleursCnx.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (reponseA != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.reply_rounded, size: 16, color: CouleursCnx.texteSecondaire),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Consumer(
                          builder: (context, ref, _) => Text(
                            'Réponse à ${_nomAuteur(ref, reponseA)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: CouleursCnx.texteSecondaire,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Annuler la réponse',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _reponseA = null),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _saisie,
                      focusNode: _focus,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: reponseA == null
                            ? 'Écrire un commentaire…'
                            : 'Écrire une réponse…',
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFFF4F6F5),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: 'Envoyer',
                    onPressed: _envoiEnCours ? null : _envoyer,
                    style: IconButton.styleFrom(
                      backgroundColor: CouleursCnx.primaire,
                      foregroundColor: Colors.white,
                    ),
                    icon: _envoiEnCours
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Nom de l'auteur : joint au commentaire, sinon lu sur son profil.
String _nomAuteur(WidgetRef ref, CommentaireAnnonce commentaire) =>
    commentaire.auteur?.nom ??
    ref.watch(personneProvider(commentaire.idUtilisateur)).value?.nom ??
    'Membre';

class _Commentaire extends ConsumerWidget {
  const _Commentaire({
    required this.noeud,
    required this.profondeur,
    required this.moi,
    required this.peutRepondre,
    required this.peutSupprimer,
    required this.surReponse,
    required this.surSuppression,
  });

  // Au-delà, l'indentation n'augmente plus : un long fil ne sort pas de l'écran.
  static const _profondeurMax = 3;

  final NoeudCommentaire noeud;
  final int profondeur;
  final Utilisateur moi;
  final bool peutRepondre;
  final bool peutSupprimer;
  final ValueChanged<CommentaireAnnonce> surReponse;
  final ValueChanged<CommentaireAnnonce> surSuppression;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final commentaire = noeud.commentaire;
    final estDeMoi = commentaire.idUtilisateur == moi.id;
    final auteur = estDeMoi
        ? PersonneAnnonce(nom: moi.nomComplet, photo: moi.photoUrl)
        : commentaire.auteur ?? ref.watch(personneProvider(commentaire.idUtilisateur)).value;
    final segments = analyserContenu(commentaire.contenu);

    return Padding(
      padding: EdgeInsets.only(left: profondeur == 0 ? 0 : 18, top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AvatarPersonne(personne: auteur, taille: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F6F5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auteur?.nom ?? 'Membre',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text.rich(
                            TextSpan(
                              children: [
                                for (final segment in segments)
                                  TextSpan(
                                    text: segment.texte,
                                    style: segment.mention
                                        ? const TextStyle(
                                            color: CouleursCnx.primaire,
                                            fontWeight: FontWeight.w600,
                                          )
                                        : null,
                                  ),
                              ],
                            ),
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              color: Color(0xFF354155),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        if (commentaire.creeLe != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 4, right: 6),
                            child: Text(
                              FormatCnx.depuis(commentaire.creeLe!),
                              style: const TextStyle(
                                fontSize: 12,
                                color: CouleursCnx.texteSecondaire,
                              ),
                            ),
                          ),
                        if (peutRepondre)
                          _Action(libelle: 'Répondre', surAppui: () => surReponse(commentaire)),
                        if (estDeMoi && peutSupprimer)
                          _Action(
                            libelle: 'Supprimer',
                            couleur: CouleursCnx.erreur,
                            surAppui: () => surSuppression(commentaire),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final reponse in noeud.reponses)
            _Commentaire(
              noeud: reponse,
              profondeur: profondeur < _profondeurMax ? profondeur + 1 : profondeur,
              moi: moi,
              peutRepondre: peutRepondre,
              peutSupprimer: peutSupprimer,
              surReponse: surReponse,
              surSuppression: surSuppression,
            ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.libelle,
    required this.surAppui,
    this.couleur = CouleursCnx.texteSecondaire,
  });

  final String libelle;
  final VoidCallback surAppui;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: surAppui,
      style: TextButton.styleFrom(
        foregroundColor: couleur,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(libelle, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
    );
  }
}

class _Intitule extends StatelessWidget {
  const _Intitule(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: CouleursCnx.texteSecondaire,
      ),
    );
  }
}

class _LignePieceJointe extends StatelessWidget {
  const _LignePieceJointe({required this.piece, required this.enCours, required this.surAppui});

  final PieceJointeAnnonce piece;
  final bool enCours;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final extension = piece.nom.contains('.') ? piece.nom.split('.').last.toLowerCase() : '';
    final icone = switch (extension) {
      'pdf' => Icons.picture_as_pdf_outlined,
      'jpg' || 'jpeg' || 'png' || 'webp' => Icons.image_outlined,
      _ => Icons.insert_drive_file_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFFF7F8F9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFE2E5E9)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: surAppui,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icone, size: 20, color: CouleursCnx.primaireVif),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    piece.nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                  ),
                ),
                if (enCours)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (surAppui != null)
                  const Icon(Icons.download_rounded, size: 20, color: CouleursCnx.primaireVif),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
