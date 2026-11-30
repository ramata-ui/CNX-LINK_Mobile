import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/defilement.dart';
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

// Requêtes (module Support du site web) : un onglet par privilège (soumises, reçues,
// en attente, CNXONE), recherche (loupe de l'en-tête) et filtre par statut, puis la
// messagerie, seule vue. Le bouton « + » suit le droit de création ; un ticket CNXONE
// n'arrive que par l'assistant, il n'a donc pas de bouton.
class EcranRequetes extends ConsumerStatefulWidget {
  const EcranRequetes({super.key, this.ongletInitial});

  // Onglet ouvert d'office (« En attente » depuis la carte du tableau de bord), s'il est visible.
  final OngletRequetes? ongletInitial;

  @override
  ConsumerState<EcranRequetes> createState() => _EcranRequetesState();
}

class _EcranRequetesState extends ConsumerState<EcranRequetes> {
  late OngletRequetes? _onglet = widget.ongletInitial;
  String? _statut;
  String _recherche = '';

  // La loupe de l'en-tête ouvre le champ de recherche sous l'en-tête.
  bool _rechercheOuverte = false;

  // Onglet affiché : celui choisi s'il est visible, sinon le premier.
  OngletRequetes _ongletActif(Map<OngletRequetes, List<RequeteSupport>> classees) =>
      classees.containsKey(_onglet) ? _onglet! : classees.keys.first;

  void _basculerRecherche() => setState(() {
    _rechercheOuverte = !_rechercheOuverte;
    if (!_rechercheOuverte) _recherche = '';
  });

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
      body: Column(
        children: [
          Entete(titre: 'Requêtes', avecRetour: true, surRecherche: _basculerRecherche),
          if (_rechercheOuverte)
            _ChampRecherche(
              surSaisie: (texte) => setState(() => _recherche = texte),
              surFermeture: _basculerRecherche,
            ),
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

    return Column(
      children: [
        if (classees.length > 1)
          CibleVisite(
            nom: 'onglets-requetes',
            child: _BarreOnglets(
              onglets: classees.keys.toList(),
              actuel: onglet,
              comptes: {for (final entree in classees.entries) entree.key: entree.value.length},
              surChoix: (choisi) => setState(() {
                _onglet = choisi;
                _statut = null;
              }),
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
                if (avecStatut) ...[
                  const SizedBox(height: 12),
                  _FiltreStatuts(
                    statut: _statut,
                    surChoix: (statut) => setState(() => _statut = statut),
                  ),
                ],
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

class _BarreOnglets extends StatelessWidget {
  const _BarreOnglets({
    required this.onglets,
    required this.actuel,
    required this.comptes,
    required this.surChoix,
  });

  final List<OngletRequetes> onglets;
  final OngletRequetes actuel;
  final Map<OngletRequetes, int> comptes;
  final ValueChanged<OngletRequetes> surChoix;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CouleursCnx.surface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final onglet in onglets)
              ElementDefilant(
                constructeur: (reveler) => InkWell(
                  onTap: () {
                    reveler();
                    surChoix(onglet);
                  },
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: onglet == actuel ? CouleursCnx.primaireVif : CouleursCnx.bordure,
                          width: onglet == actuel ? 2.5 : 1,
                        ),
                      ),
                    ),
                    child: Text(
                      '${onglet.libelle} ${comptes[onglet]}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: onglet == actuel ? CouleursCnx.texte : CouleursCnx.texteSecondaire,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Barre de recherche blanche d'un bord à l'autre, ouverte par la loupe de l'en-tête.
class _ChampRecherche extends StatelessWidget {
  const _ChampRecherche({required this.surSaisie, required this.surFermeture});

  final ValueChanged<String> surSaisie;
  final VoidCallback surFermeture;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CouleursCnx.surface,
        border: Border(bottom: BorderSide(color: CouleursCnx.bordure)),
      ),
      child: TextField(
        autofocus: true,
        onChanged: surSaisie,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Rechercher une requête',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: IconButton(
            tooltip: 'Fermer la recherche',
            icon: const Icon(Icons.close_rounded),
            onPressed: surFermeture,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// Pastilles « Tous », « En attente », « Approuvé »… dans l'ordre du cycle.
class _FiltreStatuts extends StatelessWidget {
  const _FiltreStatuts({required this.statut, required this.surChoix});

  final String? statut;
  final ValueChanged<String?> surChoix;

  @override
  Widget build(BuildContext context) {
    Widget pastille(String libelle, String? valeur) {
      final actif = statut == valeur;
      return ElementDefilant(
        constructeur: (reveler) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(libelle),
            selected: actif,
            showCheckmark: false,
            onSelected: (_) {
              reveler();
              surChoix(valeur);
            },
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: actif ? Colors.white : CouleursCnx.texte,
            ),
            selectedColor: CouleursCnx.texte,
            backgroundColor: CouleursCnx.surface,
            side: BorderSide(color: actif ? CouleursCnx.texte : CouleursCnx.bordure),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
        ),
      );
    }

    // La marge est dans le défilement : les pastilles glissent jusqu'aux bords.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          pastille('Tous', null),
          for (final valeur in ordreStatuts) pastille(libelleStatut(valeur), valeur),
        ],
      ),
    );
  }
}
