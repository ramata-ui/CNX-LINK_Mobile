import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/gestion_fichiers.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'carte_requete.dart';
import 'conversation_requete.dart';
import 'depot_support.dart';
import 'menu_actions_requete.dart';
import 'modeles_support.dart';
import 'regles_support.dart';

// Conversation d'une requête en plein écran, comme la messagerie du site web sur
// téléphone : la requête ouvre le fil au nom de son auteur, puis les messages.
// L'ouvrir marque les messages lus ; le fil se relit seul toutes les 15 secondes.
// Le bouton « i » ouvre le détail ; le « ⋮ » à côté donne les actions permises
// (approuver, rejeter, traiter, rouvrir, annuler), comme le menu du site web.
class EcranConversationRequete extends ConsumerStatefulWidget {
  const EcranConversationRequete({super.key, required this.idRequete});

  final int idRequete;

  @override
  ConsumerState<EcranConversationRequete> createState() => _EcranConversationRequeteState();
}

class _EcranConversationRequeteState extends ConsumerState<EcranConversationRequete> {
  static const _intervalleRelecture = Duration(seconds: 15);
  Timer? _relecture;

  @override
  void initState() {
    super.initState();
    _marquerLu();
    _relecture = Timer.periodic(
      _intervalleRelecture,
      (_) => ref.invalidate(commentairesRequeteProvider(widget.idRequete)),
    );
  }

  @override
  void dispose() {
    _relecture?.cancel();
    super.dispose();
  }

  // Le compteur de non-lus de la liste repart de zéro une fois la conversation lue.
  Future<void> _marquerLu() async {
    final resultat = await ref.read(depotSupportProvider).marquerLu(widget.idRequete);
    if (mounted && resultat is Succes) ref.invalidate(requetesProvider);
  }

  Future<void> _ouvrirPiece(PieceJointeRequete piece) async {
    final resultat = await ref
        .read(gestionFichiersProvider)
        .ouvrir(adresses: piece.adresses, nom: piece.nomAffiche);
    if (!mounted) return;
    if (resultat case Echec(:final erreur)) afficherMessage(context, erreur.message, erreur: true);
  }

  @override
  Widget build(BuildContext context) {
    final requete = ref.watch(requeteProvider(widget.idRequete));
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final chargee = requete.value;
    // Comme le site web : le nom de l'interlocuteur en titre, pas le numéro de ticket.
    final titre = chargee == null || utilisateur == null
        ? 'Conversation'
        : interlocuteurRequete(chargee, utilisateur);

    return Scaffold(
      body: Column(
        children: [
          Entete(
            titre: titre,
            avecRetour: true,
            afficherNotifications: false,
            action: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                BoutonRond(
                  icone: Icons.info_outline_rounded,
                  libelle: 'Détail de la requête',
                  surAppui: () => context.push(Routes.versConversation(widget.idRequete)),
                ),
                if (chargee != null && utilisateur != null) ...[
                  const SizedBox(width: 8),
                  MenuActionsRequete(requete: chargee, moi: utilisateur),
                ],
              ],
            ),
          ),
          Expanded(
            child: AffichageAsynchrone(
              formeChargement: FormeSquelette.conversation,
              valeur: requete,
              surReessai: () => ref.invalidate(requeteProvider(widget.idRequete)),
              contenu: (requete) {
                if (utilisateur == null) {
                  return const AffichageChargement(forme: FormeSquelette.conversation);
                }
                final droits = DroitsSupport.de(utilisateur);
                final recue = estRecue(
                  requete,
                  utilisateur,
                  estMembreEntreprise: droits.estMembreEntreprise,
                );
                final mienne = requete.auteur.id != null && requete.auteur.id == utilisateur.id;
                final commentaires = ref.watch(commentairesRequeteProvider(requete.id));
                // Requête d'un collègue refusée par le serveur : la requête seule reste lisible.
                final fil = [...messagesInitiaux(requete), ...?commentaires.value];

                return Column(
                  children: [
                    _Bandeau(requete: requete),
                    Expanded(
                      child: commentaires.isLoading && !commentaires.hasValue
                          ? const AffichageChargement(forme: FormeSquelette.conversation)
                          : fil.isEmpty
                          ? const AffichageVide(
                              icone: Icons.forum_outlined,
                              titre: "Aucun message pour l'instant",
                            )
                          : ListView.builder(
                              // Les plus récents en bas, comme une messagerie.
                              reverse: true,
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                              itemCount: fil.length,
                              itemBuilder: (_, index) {
                                final message = fil[fil.length - 1 - index];
                                return BulleCommentaire(
                                  commentaire: message,
                                  estMoi:
                                      message.idAuteur != null &&
                                      message.idAuteur == utilisateur.id,
                                  surPiece: droits.telecharger ? _ouvrirPiece : null,
                                );
                              },
                            ),
                    ),
                    if (estCloturee(requete.statut))
                      const _Remarque(
                        "Cette requête est clôturée : il n'est plus possible d'ajouter de message.",
                      )
                    else if (!(droits.ecrire && (mienne || recue)))
                      const _Remarque(
                        'Consultation seule : vous ne pouvez pas répondre dans cette requête.',
                      )
                    else
                      ZoneSaisieRequete(idRequete: requete.id, peutJoindre: droits.joindreMessage),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Objet, projet et statut de la requête, au-dessus du fil.
class _Bandeau extends StatelessWidget {
  const _Bandeau({required this.requete});

  final RequeteSupport requete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: CouleursCnx.surface,
        border: Border(bottom: BorderSide(color: CouleursCnx.bordure)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  requete.sujet.isEmpty ? 'Sans objet' : requete.sujet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                if (requete.nomProjet != null)
                  Text(
                    'Projet ${requete.nomProjet}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: CouleursCnx.texteSecondaire),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PastilleStatutRequete(statut: requete.statut),
        ],
      ),
    );
  }
}

class _Remarque extends StatelessWidget {
  const _Remarque(this.texte);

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
        child: Text(
          texte,
          style: const TextStyle(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            color: CouleursCnx.texteSecondaire,
          ),
        ),
      ),
    );
  }
}
