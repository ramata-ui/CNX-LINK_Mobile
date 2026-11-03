import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/onglets/bloc_fiche.dart';
import 'carte_requete.dart';
import 'depot_support.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

// Détail d'une requête et sa conversation, comme le tiroir du site web. Son auteur
// l'annule dans les six heures, la note et la rouvre une fois traitée ; une requête
// reçue en attente s'approuve ou se rejette, puis se clôture par la personne qui
// l'a en charge. Clôturée, elle passe en lecture seule.
class EcranRequete extends ConsumerWidget {
  const EcranRequete({super.key, required this.idRequete});

  final int idRequete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requete = ref.watch(requeteProvider(idRequete));
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final numero = requete.value?.numero ?? '';

    return Scaffold(
      body: Column(
        children: [
          Entete(titre: numero.isEmpty ? 'Requête' : numero, avecRetour: true),
          Expanded(
            child: AffichageAsynchrone(
              valeur: requete,
              surReessai: () => ref.invalidate(requeteProvider(idRequete)),
              contenu: (requete) => utilisateur == null
                  ? const AffichageChargement()
                  : _DetailRequete(requete: requete, utilisateur: utilisateur),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRequete extends ConsumerStatefulWidget {
  const _DetailRequete({required this.requete, required this.utilisateur});

  final RequeteSupport requete;
  final Utilisateur utilisateur;

  @override
  ConsumerState<_DetailRequete> createState() => _DetailRequeteState();
}

class _DetailRequeteState extends ConsumerState<_DetailRequete> {
  String? _actionEnCours;

  RequeteSupport get _requete => widget.requete;

  void _recharger() {
    ref.invalidate(requeteProvider(_requete.id));
    ref.invalidate(commentairesRequeteProvider(_requete.id));
    ref.invalidate(requetesProvider);
  }

  // Exécute une action, affiche son résultat et relit la requête.
  Future<void> _executer(String action, Future<Resultat<void>> Function(DepotSupport depot) appel, String succes) async {
    setState(() => _actionEnCours = action);
    final resultat = await appel(ref.read(depotSupportProvider));
    if (!mounted) return;
    setState(() => _actionEnCours = null);
    switch (resultat) {
      case Succes():
        afficherMessage(context, succes);
        _recharger();
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  Future<void> _ouvrirPiece(PieceJointeRequete piece) async {
    final resultat = await ref.read(gestionFichiersProvider).ouvrir(adresses: piece.adresses, nom: piece.nomAffiche);
    if (!mounted) return;
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  @override
  Widget build(BuildContext context) {
    final moi = widget.utilisateur;
    final droits = DroitsSupport.de(moi);
    final requete = _requete;
    final recue = estRecue(requete, moi, estMembreEntreprise: droits.estMembreEntreprise);
    final mienne = requete.auteur.id != null && requete.auteur.id == moi.id;
    final commentaires = ref.watch(commentairesRequeteProvider(requete.id));
    // Un accès refusé par le serveur laisse simplement le fil vide.
    final fil = commentaires.value ?? const <CommentaireRequete>[];
    final motif = motifRejet(requete.statut, fil);
    final charge = priseEnCharge(requete, moi.id);
    final agent = requete.cycle?.agent ?? requete.agent;
    final lectureSeule = estCloturee(requete.statut);
    final peutEcrire = droits.ecrire && (mienne || recue);

    // Pris en charge par quelqu'un d'autre : approuver ou rejeter lui revient.
    final moderable = recue && requete.statut == 'pending' && droits.moderer && !(agent != null && agent.id != moi.id);
    final traitable = recue &&
        requete.statut == 'approved' &&
        droits.traiter &&
        (charge.etat == PriseEnCharge.moi || charge.etat == PriseEnCharge.inconnu);
    final annulable = !recue && mienne && droits.annuler && peutEtreAnnulee(requete);
    final priorite = requete.libellePriorite ?? _libellePriorite(requete.priorite);

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: CouleursCnx.primaire,
            onRefresh: () {
              ref.invalidate(commentairesRequeteProvider(requete.id));
              return ref.refresh(requeteProvider(requete.id).future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                BlocFiche(
                  enfant: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          PastilleStatutRequete(statut: requete.statut),
                          if (priorite != null) PastillePriorite(libelle: priorite),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(requete.sujet, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.25)),
                      const SizedBox(height: 6),
                      Text(
                        [
                          ?requete.type,
                          if (recue || !mienne) requete.auteur.nom,
                          if (requete.creeLe != null) '${FormatCnx.date(requete.creeLe)} ${FormatCnx.heure(requete.creeLe!)}',
                        ].join(' · '),
                        style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                      ),
                      if (requete.nomProjet != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.folder_outlined, size: 16, color: CouleursCnx.texteSecondaire),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(requete.nomProjet!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ],
                      if (motif != null) ...[
                        const SizedBox(height: 12),
                        _Encadre(
                          fond: const Color(0xFFFDECEC),
                          bordure: const Color(0xFFF4D3D3),
                          enfant: Text(
                            'Motif du rejet : $motif',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFB53434)),
                          ),
                        ),
                      ],
                      if (requete.description.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(requete.description, style: const TextStyle(fontSize: 14, height: 1.5, color: CouleursCnx.texteCorps)),
                      ],
                      if (requete.corpsEmail != null) ...[
                        const SizedBox(height: 12),
                        _Encadre(
                          titre: "Corps de l'email (lettre formelle)",
                          enfant: Text(requete.corpsEmail!, style: const TextStyle(fontSize: 13, height: 1.5)),
                        ),
                      ],
                      if (droits.telecharger && requete.piecesJointes.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        for (final piece in requete.piecesJointes) _LienPiece(piece: piece, surAppui: () => _ouvrirPiece(piece)),
                      ],
                      if (requete.noteResolution != null) ...[
                        const SizedBox(height: 12),
                        _Encadre(titre: 'Résolution', enfant: Text(requete.noteResolution!, style: const TextStyle(fontSize: 13, height: 1.5))),
                      ],
                      if (recue && requete.notation != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Note client : ${requete.notation!.note}/5'
                          '${requete.notation!.commentaire == null ? '' : ' · « ${requete.notation!.commentaire} »'}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CouleursCnx.primaire),
                        ),
                      ],
                    ],
                  ),
                ),
                if (annulable)
                  _BoutonAction(
                    libelle: 'Annuler la requête',
                    icone: Icons.cancel_outlined,
                    danger: true,
                    enCours: _actionEnCours == 'annulation',
                    surAppui: _actionEnCours != null ? null : _annuler,
                  ),
                if (moderable)
                  Row(
                    children: [
                      Expanded(
                        child: _BoutonAction(
                          libelle: 'Rejeter',
                          icone: Icons.close_rounded,
                          danger: true,
                          enCours: _actionEnCours == 'rejet',
                          surAppui: _actionEnCours != null ? null : _rejeter,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BoutonAction(
                          libelle: 'Approuver',
                          icone: Icons.check_rounded,
                          plein: true,
                          enCours: _actionEnCours == 'approbation',
                          surAppui: _actionEnCours != null
                              ? null
                              : () => _executer('approbation', (d) => d.approuver(requete.id), 'Requête approuvée.'),
                        ),
                      ),
                    ],
                  ),
                if (recue && requete.statut != 'pending' && charge.etat == PriseEnCharge.autre)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Pris en charge par ${charge.nom ?? 'un collègue'}',
                      style: const TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                    ),
                  ),
                if (traitable)
                  _BoutonAction(
                    libelle: 'Marquer comme traitée',
                    icone: Icons.task_alt_rounded,
                    plein: true,
                    enCours: _actionEnCours == 'traitement',
                    surAppui: _actionEnCours != null ? null : _traiter,
                  ),
                if (!recue && mienne && droits.noter && requete.statut == 'treated')
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _CarteNotation(
                      notation: requete.notation,
                      enCours: _actionEnCours == 'notation',
                      surNotation: (note, commentaire) =>
                          _executer('notation', (d) => d.noter(requete.id, note, commentaire), 'Merci pour votre note !'),
                    ),
                  ),
                // La réponse ne suffit pas : la requête repasse « En attente » pour tous ses destinataires.
                if (!recue && mienne && requete.statut == 'treated')
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _Encadre(
                      enfant: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'La réponse ne suffit pas ? Rouvrez la requête : elle repasse « En attente » '
                            "et tous les destinataires pourront l'accepter de nouveau.",
                            style: TextStyle(fontSize: 13, height: 1.4),
                          ),
                          _BoutonAction(
                            libelle: 'Rouvrir la requête',
                            icone: Icons.replay_rounded,
                            enCours: _actionEnCours == 'reouverture',
                            surAppui: _actionEnCours != null
                                ? null
                                : () => _executer(
                                      'reouverture',
                                      (d) => d.rouvrir(requete.id),
                                      'Requête rouverte : elle repasse « En attente ».',
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                BlocFiche(intitule: 'Suivi', enfant: _Suivi(etapes: etapesSuivi(requete, recue: recue))),
                const SizedBox(height: 16),
                const Text('Commentaires', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (commentaires.isLoading && !commentaires.hasValue)
                  const Padding(padding: EdgeInsets.all(20), child: AffichageChargement())
                else if (fil.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      "Aucun commentaire pour l'instant",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: CouleursCnx.texteSecondaire),
                    ),
                  )
                else
                  for (final commentaire in fil)
                    _BulleCommentaire(
                      commentaire: commentaire,
                      estMoi: commentaire.idAuteur != null && commentaire.idAuteur == moi.id,
                      surPiece: droits.telecharger ? _ouvrirPiece : null,
                    ),
              ],
            ),
          ),
        ),
        if (lectureSeule)
          const _BandeauBas("Cette requête est clôturée : il n'est plus possible d'ajouter de commentaire.")
        else if (!peutEcrire)
          const _BandeauBas('Consultation seule : vous ne pouvez pas répondre dans cette requête.')
        else
          _ZoneSaisie(idRequete: requete.id, peutJoindre: droits.joindreMessage),
      ],
    );
  }

  String? _libellePriorite(String? code) {
    if (code == null) return null;
    final priorites = ref.watch(prioritesRequeteProvider).value ?? const <PrioriteRequete>[];
    return priorites.where((p) => p.code == code).firstOrNull?.libelle ?? code;
  }

  Future<void> _annuler() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler la requête'),
        content: const Text('Voulez-vous annuler cette requête ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Retour')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: CouleursCnx.erreur),
            child: const Text('Annuler la requête'),
          ),
        ],
      ),
    );
    if (confirme ?? false) await _executer('annulation', (d) => d.annuler(_requete.id), 'Requête annulée.');
  }

  Future<void> _rejeter() async {
    final motif = await _demanderTexte(
      titre: 'Rejeter la requête',
      libelle: 'Motif du rejet',
      indication: 'Expliquez pourquoi la requête est rejetée',
      bouton: 'Rejeter',
      danger: true,
    );
    if (motif != null) await _executer('rejet', (d) => d.rejeter(_requete.id, motif), 'Requête rejetée.');
  }

  Future<void> _traiter() async {
    final note = await _demanderTexte(
      titre: 'Marquer comme traitée',
      libelle: 'Comment cette demande a-t-elle été traitée ?',
      indication: 'Ex. : correction appliquée, procédure expliquée…',
      bouton: 'Confirmer',
    );
    if (note != null) await _executer('traitement', (d) => d.traiter(_requete.id, note), 'Requête marquée comme traitée.');
  }

  // Fenêtre avec un texte obligatoire ; null si l'utilisateur renonce.
  Future<String?> _demanderTexte({
    required String titre,
    required String libelle,
    required String indication,
    required String bouton,
    bool danger = false,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => _FenetreTexte(titre: titre, libelle: libelle, indication: indication, bouton: bouton, danger: danger),
    );
  }
}

class _FenetreTexte extends StatefulWidget {
  const _FenetreTexte({
    required this.titre,
    required this.libelle,
    required this.indication,
    required this.bouton,
    required this.danger,
  });

  final String titre;
  final String libelle;
  final String indication;
  final String bouton;
  final bool danger;

  @override
  State<_FenetreTexte> createState() => _FenetreTexteState();
}

class _FenetreTexteState extends State<_FenetreTexte> {
  final _texte = TextEditingController();

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titre),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.libelle, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _texte,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: widget.indication),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        TextButton(
          onPressed: _texte.text.trim().isEmpty ? null : () => Navigator.pop(context, _texte.text.trim()),
          style: TextButton.styleFrom(foregroundColor: widget.danger ? CouleursCnx.erreur : CouleursCnx.primaire),
          child: Text(widget.bouton),
        ),
      ],
    );
  }
}

// Saisie d'un commentaire, avec une pièce jointe selon le droit.
class _ZoneSaisie extends ConsumerStatefulWidget {
  const _ZoneSaisie({required this.idRequete, required this.peutJoindre});

  final int idRequete;
  final bool peutJoindre;

  @override
  ConsumerState<_ZoneSaisie> createState() => _ZoneSaisieState();
}

class _ZoneSaisieState extends ConsumerState<_ZoneSaisie> {
  final _saisie = TextEditingController();
  File? _fichier;
  bool _envoiEnCours = false;

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  Future<void> _joindre() async {
    final choisis = await ref.read(gestionFichiersProvider).choisir();
    if (choisis.isNotEmpty && mounted) setState(() => _fichier = choisis.first);
  }

  Future<void> _envoyer() async {
    if (_envoiEnCours || (_saisie.text.trim().isEmpty && _fichier == null)) return;
    setState(() => _envoiEnCours = true);
    final resultat = await ref.read(depotSupportProvider).envoyerCommentaire(widget.idRequete, _saisie.text, fichier: _fichier);
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    switch (resultat) {
      case Succes():
        _saisie.clear();
        setState(() => _fichier = null);
        ref.invalidate(commentairesRequeteProvider(widget.idRequete));
      case Echec(:final erreur):
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      decoration: const BoxDecoration(
        color: CouleursCnx.surface,
        border: Border(top: BorderSide(color: CouleursCnx.bordure)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_fichier != null)
              InputChip(
                label: Text(_fichier!.uri.pathSegments.last, overflow: TextOverflow.ellipsis),
                avatar: const Icon(Icons.attach_file_rounded, size: 16),
                onDeleted: _envoiEnCours ? null : () => setState(() => _fichier = null),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (widget.peutJoindre)
                  IconButton(
                    tooltip: 'Joindre un fichier',
                    onPressed: _envoiEnCours ? null : _joindre,
                    icon: const Icon(Icons.attach_file_rounded, color: CouleursCnx.texteSecondaire),
                  ),
                Expanded(
                  child: TextField(
                    controller: _saisie,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'Écrire un message…'),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: 'Envoyer',
                  onPressed: _envoiEnCours ? null : _envoyer,
                  style: IconButton.styleFrom(backgroundColor: CouleursCnx.primaire),
                  icon: _envoiEnCours
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BulleCommentaire extends StatelessWidget {
  const _BulleCommentaire({required this.commentaire, required this.estMoi, this.surPiece});

  final CommentaireRequete commentaire;
  final bool estMoi;
  final ValueChanged<PieceJointeRequete>? surPiece;

  @override
  Widget build(BuildContext context) {
    final couleurTexte = estMoi ? Colors.white : CouleursCnx.texte;
    final piece = commentaire.pieceJointe;

    return Align(
      alignment: estMoi ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: estMoi ? CouleursCnx.primaire : CouleursCnx.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(estMoi ? 14 : 4),
            bottomRight: Radius.circular(estMoi ? 4 : 14),
          ),
          border: estMoi ? null : Border.all(color: const Color(0xFFEDEFF2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!estMoi)
              Text(commentaire.nomAuteur, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: CouleursCnx.primaire)),
            if (commentaire.texte.isNotEmpty) Text(commentaire.texte, style: TextStyle(fontSize: 14, height: 1.35, color: couleurTexte)),
            if (piece != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: InkWell(
                  onTap: surPiece == null ? null : () => surPiece!(piece),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: estMoi ? const Color(0x33FFFFFF) : const Color(0xFFF1F2F4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.insert_drive_file_outlined, size: 18, color: couleurTexte),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            piece.nomAffiche,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: couleurTexte),
                          ),
                        ),
                        if (surPiece != null) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.download_rounded, size: 16, color: couleurTexte),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (commentaire.date != null) ...[
              const SizedBox(height: 2),
              Text(
                '${FormatCnx.date(commentaire.date)} ${FormatCnx.heure(commentaire.date!)}',
                style: TextStyle(fontSize: 11, color: estMoi ? const Color(0xFFD1FADF) : CouleursCnx.texteSecondaire),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Suivi extends StatelessWidget {
  const _Suivi({required this.etapes});

  final List<EtapeSuivi> etapes;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final etape in etapes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: etape.faite
                        ? CouleursCnx.primaireVif
                        : etape.annulee
                            ? const Color(0xFFB53434)
                            : CouleursCnx.bordure,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(etape.libelle, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      if (etape.precision != null)
                        Text(etape.precision!, style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// Note de la résolution par son auteur : une seule fois, puis en lecture seule.
class _CarteNotation extends StatefulWidget {
  const _CarteNotation({required this.notation, required this.enCours, required this.surNotation});

  final NotationRequete? notation;
  final bool enCours;
  final void Function(int note, String commentaire) surNotation;

  @override
  State<_CarteNotation> createState() => _CarteNotationState();
}

class _CarteNotationState extends State<_CarteNotation> {
  final _commentaire = TextEditingController();
  int _note = 0;

  @override
  void dispose() {
    _commentaire.dispose();
    super.dispose();
  }

  Widget _etoiles(int valeur, {ValueChanged<int>? surChoix}) {
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            onTap: surChoix == null ? null : () => surChoix(i),
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(
                i <= valeur ? Icons.star_rounded : Icons.star_outline_rounded,
                size: surChoix == null ? 22 : 32,
                color: const Color(0xFFF5A524),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final notation = widget.notation;
    if (notation != null) {
      return _Encadre(
        titre: 'Votre note',
        enfant: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _etoiles(notation.note),
            if (notation.commentaire != null) ...[
              const SizedBox(height: 6),
              Text('« ${notation.commentaire} »', style: const TextStyle(fontSize: 13, height: 1.4)),
            ],
          ],
        ),
      );
    }

    return _Encadre(
      fond: const Color(0xFFF4F9FF),
      bordure: const Color(0xFFD6E9FF),
      titre: 'Comment évaluez-vous la résolution de cette demande ?',
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _etoiles(_note, surChoix: (note) => setState(() => _note = note)),
          const SizedBox(height: 10),
          TextField(
            controller: _commentaire,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Un commentaire à ajouter ? (optionnel)'),
          ),
          _BoutonAction(
            libelle: 'Envoyer ma note',
            icone: Icons.star_rounded,
            plein: true,
            enCours: widget.enCours,
            surAppui: _note == 0 || widget.enCours ? null : () => widget.surNotation(_note, _commentaire.text),
          ),
        ],
      ),
    );
  }
}

class _LienPiece extends StatelessWidget {
  const _LienPiece({required this.piece, required this.surAppui});

  final PieceJointeRequete piece;
  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: surAppui,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            const Icon(Icons.attach_file_rounded, size: 18, color: CouleursCnx.primaire),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                piece.nomAffiche,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CouleursCnx.primaire),
              ),
            ),
            const Icon(Icons.download_rounded, size: 18, color: CouleursCnx.primaire),
          ],
        ),
      ),
    );
  }
}

class _Encadre extends StatelessWidget {
  const _Encadre({required this.enfant, this.titre, this.fond = const Color(0xFFFAFBFB), this.bordure = CouleursCnx.bordure});

  final Widget enfant;
  final String? titre;
  final Color fond;
  final Color bordure;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(12), border: Border.all(color: bordure)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titre != null) ...[
            Text(titre!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
          ],
          enfant,
        ],
      ),
    );
  }
}

class _BoutonAction extends StatelessWidget {
  const _BoutonAction({
    required this.libelle,
    required this.icone,
    required this.surAppui,
    this.enCours = false,
    this.plein = false,
    this.danger = false,
  });

  final String libelle;
  final IconData icone;
  final VoidCallback? surAppui;
  final bool enCours;
  final bool plein;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final couleur = danger ? CouleursCnx.erreur : CouleursCnx.primaire;
    final icon = enCours
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: plein ? Colors.white : couleur),
          )
        : Icon(icone);
    final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: plein
          ? FilledButton.icon(
              onPressed: surAppui,
              icon: icon,
              label: Text(libelle),
              style: FilledButton.styleFrom(backgroundColor: couleur, minimumSize: const Size.fromHeight(46), shape: forme),
            )
          : OutlinedButton.icon(
              onPressed: surAppui,
              icon: icon,
              label: Text(libelle),
              style: OutlinedButton.styleFrom(
                foregroundColor: couleur,
                backgroundColor: CouleursCnx.surface,
                minimumSize: const Size.fromHeight(46),
                side: BorderSide(color: danger ? const Color(0xFFF4D3D3) : CouleursCnx.bordure),
                shape: forme,
              ),
            ),
    );
  }
}

class _BandeauBas extends StatelessWidget {
  const _BandeauBas(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Color(0xFFFAFBFB),
        border: Border(top: BorderSide(color: CouleursCnx.bordure)),
      ),
      child: SafeArea(
        top: false,
        child: Text(texte, style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: CouleursCnx.texteSecondaire)),
      ),
    );
  }
}
