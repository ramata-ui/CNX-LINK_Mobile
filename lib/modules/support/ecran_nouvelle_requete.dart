import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/bouton_degrade.dart';
import '../../composants/champ_texte.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/fichiers/classement_document.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/privileges.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import '../pipeline/depot_pipeline.dart';
import '../pipeline/modeles_pipeline.dart';
import '../pipeline/regles_pipeline.dart';
import 'depot_support.dart';
import 'modeles_support.dart';
import 'regles_support.dart';
import 'widgets/champs_nouvelle_requete.dart';
import 'widgets/feuille_requete_envoyee.dart';

// Création d'une requête, comme le tiroir « Nouvelle requête » du site web,
// selon la maquette « 17b » : feuille blanche sur fond gris, catégorie puis type
// du catalogue (chacun s'ouvre en feuille), projet concerné pour le type
// « Projet », priorité en pilules, objet, description (facultative en catégorie
// « Classique »), pièce jointe selon le droit. Après l'envoi, Linky confirme.
class EcranNouvelleRequete extends ConsumerStatefulWidget {
  const EcranNouvelleRequete({super.key, this.idProjetInitial, this.preRemplissage});

  final int? idProjetInitial;

  // Demande venue de Mes demandes (accès, offre, engagement, support) : champs pré-remplis.
  final PreRemplissageRequete? preRemplissage;

  @override
  ConsumerState<EcranNouvelleRequete> createState() => _EcranNouvelleRequeteState();
}

class _EcranNouvelleRequeteState extends ConsumerState<EcranNouvelleRequete> {
  final _sujet = TextEditingController();
  final _description = TextEditingController();
  CategorieSupport? _categorie;
  TypeSupport? _type;
  String? _priorite;
  late int? _idProjet = widget.idProjetInitial;
  FichierClasse? _fichier;
  bool _envoiEnCours = false;
  bool _touche = false;
  String? _erreur;

  // Type imposé par la cible de la demande : catégorie et type ne se changent pas.
  bool _typeVerrouille = false;
  bool _catalogueApplique = false;

  @override
  void initState() {
    super.initState();
    final pre = widget.preRemplissage;
    _sujet.text = pre?.sujet ?? '';
    _description.text = pre?.description ?? '';
    // Après une première tentative, les erreurs disparaissent pendant la saisie.
    for (final controleur in [_sujet, _description]) {
      controleur.addListener(() {
        if (_touche) setState(() {});
      });
    }
  }

  // Une fois le catalogue et les priorités chargés : type de la cible (verrouillé),
  // sinon type du libellé pré-rempli, et priorité retrouvée par son libellé ou son code.
  void _appliquerPreRemplissage(
    List<CategorieSupport> categories,
    List<PrioriteRequete> priorites,
  ) {
    final pre = widget.preRemplissage;
    if (_catalogueApplique || pre == null) return;
    _catalogueApplique = true;
    final cible = typeDeLaCible(categories, pre.cible);
    final choix = cible ?? typeDeLibelle(categories, pre.type);
    if (choix != null) {
      _categorie = choix.categorie;
      _type = choix.type;
      _typeVerrouille = cible != null;
    }
    final voulue = (pre.priorite ?? '').toLowerCase();
    _priorite ??= priorites
        .where((p) => p.code.toLowerCase() == voulue || p.libelle.toLowerCase() == voulue)
        .firstOrNull
        ?.code;
  }

  @override
  void dispose() {
    _sujet.dispose();
    _description.dispose();
    super.dispose();
  }

  void _fermer() => context.canPop() ? context.pop() : context.go(Routes.requetes);

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesSupportProvider);
    final priorites = ref.watch(prioritesRequeteProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFE9EDEB),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Haut(surRetour: _fermer),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                child: ColoredBox(
                  color: CouleursCnx.surface,
                  child: Column(
                    children: [
                      const _Poignee(),
                      Expanded(
                        child: AffichageAsynchrone(
                          formeChargement: FormeSquelette.fiche,
                          valeur: categories,
                          surReessai: () => ref.invalidate(categoriesSupportProvider),
                          contenu: (categories) => AffichageAsynchrone(
                            formeChargement: FormeSquelette.fiche,
                            valeur: priorites,
                            surReessai: () => ref.invalidate(prioritesRequeteProvider),
                            contenu: (priorites) => _formulaire(categories, priorites),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formulaire(List<CategorieSupport> categories, List<PrioriteRequete> priorites) {
    _appliquerPreRemplissage(categories, priorites);
    final utilisateur = ref.watch(utilisateurConnecteProvider).value;
    final droits = utilisateur == null ? null : DroitsSupport.de(utilisateur);
    final projets = _projetsPossibles(utilisateur?.peut('client.pipeline') ?? false);
    final champProjet = estTypeProjet(_type);
    final descriptionFacultative = _categorie?.code == 'classique';
    String? requis(bool manquant) => _touche && manquant ? 'Ce champ est requis' : null;
    const espace = SizedBox(height: 14);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
            children: [
              ListeDouce<CategorieSupport>(
                libelle: 'Catégorie',
                indication: 'Sélectionner une catégorie',
                valeur: _categorie,
                options: [
                  for (final c in categories)
                    if (c.actif) (valeur: c, libelle: c.libelle),
                ],
                erreur: requis(_categorie == null),
                surChoix: _envoiEnCours || _typeVerrouille
                    ? null
                    : (categorie) => setState(() {
                        if (categorie != _categorie) _type = null;
                        _categorie = categorie;
                      }),
              ),
              espace,
              ListeDouce<TypeSupport>(
                libelle: 'Type de requête',
                indication: _categorie == null
                    ? "Choisissez d'abord une catégorie"
                    : 'Sélectionner un type',
                valeur: _type,
                sousTitreFeuille: _categorie == null
                    ? null
                    : 'Catégorie « ${_categorie!.libelle} »',
                options: [
                  for (final t in _categorie?.types ?? const <TypeSupport>[])
                    if (t.actif) (valeur: t, libelle: t.libelle),
                ],
                erreur: requis(_type == null),
                surChoix: _envoiEnCours || _typeVerrouille || _categorie == null
                    ? null
                    : (type) => setState(() => _type = type),
              ),
              if (champProjet) ...[
                espace,
                projets.isEmpty
                    ? const RemarqueChamp(
                        libelle: 'Projet concerné',
                        texte: "Vous n'avez aucun projet en cours pour le moment.",
                      )
                    : ListeDouce<int>(
                        libelle: 'Projet concerné',
                        indication: 'Sélectionner un projet',
                        valeur: projets.any((p) => p.id == _idProjet) ? _idProjet : null,
                        options: [for (final p in projets) (valeur: p.id, libelle: p.nom)],
                        erreur: requis(!projets.any((p) => p.id == _idProjet)),
                        surChoix: _envoiEnCours ? null : (id) => setState(() => _idProjet = id),
                      ),
              ],
              espace,
              PrioritesEnPilules(
                priorites: priorites,
                valeur: _priorite,
                erreur: requis(_priorite == null),
                surChoix: _envoiEnCours ? null : (code) => setState(() => _priorite = code),
              ),
              espace,
              ChampTexte(
                libelle: 'Objet',
                indication: "Entrer l'objet de la requête",
                controleur: _sujet,
                doux: true,
                erreur: requis(_sujet.text.trim().isEmpty),
              ),
              espace,
              ChampTexte(
                libelle: descriptionFacultative ? 'Description (optionnelle)' : 'Description',
                indication: 'Décrivez votre besoin…',
                controleur: _description,
                lignes: 4,
                doux: true,
                erreur: requis(!descriptionFacultative && _description.text.trim().isEmpty),
              ),
              if (droits?.joindreCreation ?? false) ...[
                espace,
                ZonePieceJointe(
                  fichier: _fichier,
                  surChoix: _envoiEnCours ? null : _choisirFichier,
                  surRetrait: _envoiEnCours ? null : () => setState(() => _fichier = null),
                ),
              ],
              if (_erreur != null) ...[espace, BandeauErreur(_erreur!)],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
            child: BoutonDegrade(
              libelle: 'Soumettre',
              icone: Icons.send_rounded,
              enCours: _envoiEnCours,
              surAppui: () => _soumettre(projets, descriptionFacultative),
            ),
          ),
        ),
      ],
    );
  }

  // Projets de l'étape Projet du pipeline (plus celui de la fiche d'où l'on vient), avec le Pipeline seulement.
  List<AffairePipeline> _projetsPossibles(bool voitPipeline) {
    if (!voitPipeline) return const [];
    final affaires = ref.watch(affairesProvider).value ?? const <AffairePipeline>[];
    return affaires
        .where((a) => a.id == widget.idProjetInitial || etapeDe(a) == EtapePipeline.projet)
        .toList();
  }

  Future<void> _choisirFichier() async {
    final fichier = await choisirFichierClasse(context, ref, module: 'support');
    if (fichier != null && mounted) setState(() => _fichier = fichier);
  }

  Future<void> _soumettre(List<AffairePipeline> projets, bool descriptionFacultative) async {
    setState(() => _touche = true);
    final champProjet = estTypeProjet(_type);
    final projetChoisi = projets.any((p) => p.id == _idProjet) ? _idProjet : null;
    final valide =
        _type != null &&
        _priorite != null &&
        _sujet.text.trim().isNotEmpty &&
        (descriptionFacultative || _description.text.trim().isNotEmpty) &&
        !(champProjet && projets.isNotEmpty && projetChoisi == null);
    if (!valide || _envoiEnCours) return;

    setState(() {
      _envoiEnCours = true;
      _erreur = null;
    });
    final resultat = await ref
        .read(depotSupportProvider)
        .creer(
          sujet: _sujet.text,
          idType: _type!.id,
          priorite: _priorite!,
          description: _description.text,
          idProjet: champProjet ? projetChoisi : null,
          idOffre: widget.preRemplissage?.idOffre,
          idDomaine: widget.preRemplissage?.idDomaine,
          fichier: _fichier,
        );
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
    switch (resultat) {
      case Succes(donnee: final idRequete):
        ref.invalidate(requetesProvider);
        await _confirmer(idRequete);
      case Echec(:final erreur):
        setState(() => _erreur = erreur.message);
    }
  }

  // « Voir la requête » remplace le formulaire par la requête créée (ou par
  // l'onglet « Soumises » si le serveur n'a pas donné son numéro).
  Future<void> _confirmer(int? idRequete) async {
    final voir = await afficherRequeteEnvoyee(context);
    if (!mounted) return;
    if (voir != true) return _fermer();
    context.pushReplacement(
      idRequete == null
          ? Routes.versRequetes(onglet: OngletRequetes.soumises.name)
          : Routes.versConversation(idRequete),
    );
  }
}

class _Haut extends StatelessWidget {
  const _Haut({required this.surRetour});

  final VoidCallback surRetour;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      child: Row(
        children: [
          Tooltip(
            message: 'Retour',
            child: Material(
              color: Colors.white.withValues(alpha: 0.7),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: surRetour,
                child: const SizedBox.square(
                  dimension: 44,
                  child: Icon(Icons.arrow_back_rounded, size: 21),
                ),
              ),
            ),
          ),
          const Expanded(
            child: Text(
              'Requêtes',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF8A92A6)),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }
}

// Poignée et titre centré en haut de la feuille.
class _Poignee extends StatelessWidget {
  const _Poignee();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 16),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD5D9E0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Nouvelle requête',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
