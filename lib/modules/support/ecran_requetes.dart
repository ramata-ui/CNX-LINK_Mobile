import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/champ_recherche.dart';
import '../../composants/entete.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/linky.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../visite_guidee/cible_visite.dart';
import 'depot_support.dart';
import 'liste_conversations.dart';
import 'modeles_support.dart';
import 'regles_support.dart';
import 'widgets/filtres_requetes.dart';

// Requêtes (module Support du site web) : un onglet par privilège (soumises, reçues,
// en attente, CNXONE), recherche et filtre par statut, puis la
// messagerie, seule vue. Le bouton « + » suit le droit de création ; un ticket CNXONE
// n'arrive que par l'assistant, il n'a donc pas de bouton.
class EcranRequetes extends ConsumerStatefulWidget {
  const EcranRequetes({super.key, this.ongletInitial, this.rechercheInitiale});

  // Onglet ouvert d'office (« En attente » depuis la carte du tableau de bord), s'il est visible.
  final OngletRequetes? ongletInitial;

  // Recherche déjà saisie (nom de l'offre depuis Mes demandes) ; l'effacer montre les autres.
  final String? rechercheInitiale;

  @override
  ConsumerState<EcranRequetes> createState() => _EcranRequetesState();
}

class _EcranRequetesState extends ConsumerState<EcranRequetes> {
  late final _champRecherche = TextEditingController(text: widget.rechercheInitiale);
  late OngletRequetes? _onglet = widget.ongletInitial;
  String? _statut;

  String get _recherche => _champRecherche.text;

  @override
  void dispose() {
    _champRecherche.dispose();
    super.dispose();
  }

  // Onglet affiché : celui choisi s'il est visible, sinon le premier.
  OngletRequetes _ongletActif(Map<OngletRequetes, List<RequeteSupport>> classees) =>
      classees.containsKey(_onglet) ? _onglet! : classees.keys.first;

  // Une seule vue, la messagerie. Toucher une ligne ouvre la conversation avec son
  // droit, sinon le détail ; une requête annulée ne s'ouvre pas en détail (site web).
  void _ouvrir(RequeteSupport requete, DroitsSupport droits) {
    if (droits.voirMessagerie) {
      context.push(Routes.versMessagerieRequete(requete.id));
    } else if (droits.ouvrirDetail && requete.statut != 'cancelled') {
      context.push(Routes.versConversation(requete.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final requetes = ref.watch(requetesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      body: Column(
        children: [
          const Entete(titre: 'Requêtes', avecRetour: true),
          Expanded(
            child: utilisateur == null
                ? const AffichageChargement()
                : AffichageAsynchrone(
                    valeur: requetes,
                    surReessai: () => ref.invalidate(requetesProvider),
                    contenu: (liste) => _contenu(liste, utilisateur),
                  ),
          ),
        ],
      ),
      floatingActionButton: _boutonNouvelle(utilisateur),
    );
  }

  Widget? _boutonNouvelle(Utilisateur? utilisateur) {
    if (utilisateur == null ||
        !DroitsSupport.de(utilisateur).creer ||
        _onglet == OngletRequetes.cnxone) {
      return null;
    }
    return CibleVisite(
      nom: 'nouvelle-requete',
      child: FloatingActionButton(
        onPressed: () => context.push(Routes.nouvelleRequete),
        tooltip: 'Nouvelle requête',
        backgroundColor: CouleursCnx.primaire,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  Widget _contenu(List<RequeteSupport> liste, Utilisateur utilisateur) {
    final droits = DroitsSupport.de(utilisateur);
    final classees = classerRequetes(liste, utilisateur, droits);
    if (classees.isEmpty) {
      return const AffichageVide(
        titre: 'Requêtes indisponibles',
        texte: "Votre compte n'a accès à aucune liste de requêtes.",
      );
    }
    final onglet = _ongletActif(classees);
    final avecStatut = onglet != OngletRequetes.attente;
    final affichees = filtrerRequetes(
      classees[onglet]!,
      recherche: _recherche,
      statut: avecStatut ? _statut : null,
    );

    // Maquette « 16 » : recherche en pilule et bouton de filtre par statut, puis
    // les onglets en pilules, puis la liste blanche d'un bord à l'autre.
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: ChampRecherche(
                  controleur: _champRecherche,
                  indication: 'Rechercher une requête',
                  surChangement: (_) => setState(() {}),
                ),
              ),
              if (avecStatut) ...[
                const SizedBox(width: 10),
                BoutonFiltreStatut(
                  statut: _statut,
                  surChoix: (statut) => setState(() => _statut = statut),
                ),
              ],
            ],
          ),
        ),
        if (classees.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: CibleVisite(
              nom: 'onglets-requetes',
              child: OngletsRequetes(
                onglets: classees.keys.toList(),
                actuel: onglet,
                comptes: {for (final entree in classees.entries) entree.key: entree.value.length},
                surChoix: (choisi) => setState(() {
                  _onglet = choisi;
                  _statut = null;
                }),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            color: CouleursCnx.primaire,
            onRefresh: () => ref.refresh(requetesProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // Pas de marge sur les côtés : les listes collent aux bords.
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                const SizedBox(height: 12),
                if (affichees.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
                    // Comme la recherche du site web : Linky réfléchit quand la saisie ne trouve rien.
                    child: _recherche.trim().isNotEmpty
                        ? AffichageVide(
                            linky: ExpressionLinky.reflechit,
                            titre: 'Aucun résultat',
                            texte: 'Aucune correspondance pour « ${_recherche.trim()} ».',
                          )
                        : AffichageVide(
                            icone: Icons.support_agent_rounded,
                            titre: 'Aucune requête',
                            texte: _statut != null
                                ? 'Aucune requête ne correspond à ces filtres.'
                                : _texteVide(onglet),
                          ),
                  )
                else
                  ListeConversations(
                    requetes: affichees,
                    moi: utilisateur,
                    surAppui: (requete) => _ouvrir(requete, droits),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _texteVide(OngletRequetes onglet) => switch (onglet) {
    OngletRequetes.soumises => 'Aucune requête soumise.',
    OngletRequetes.recues => 'Aucune requête reçue.',
    OngletRequetes.attente => 'Aucune requête en attente.',
    OngletRequetes.cnxone => 'Aucun ticket CNXONE.',
  };
}
