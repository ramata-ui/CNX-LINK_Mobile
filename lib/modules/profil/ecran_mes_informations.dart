import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/etats_affichage.dart';
import '../../composants/linky.dart';
import '../../composants/messages.dart';
import '../../composants/recadrage_photo.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/format/format_cnx.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/session/utilisateur.dart';
import '../../noyau/session/utilisateur_connecte.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_profil.dart';
import 'feuilles_securite.dart';
import 'modeles_profil.dart';

// « Mes informations », comme la maquette et la page Mon profil du site web :
// photo, prénom, nom, organisation (grisée), domaine d'expertise, description,
// pays, fonction, téléphone, e-mail (grisé), « Changer le mot de passe », puis
// « Mettre à jour », actif seulement après une modification.
class EcranMesInformations extends ConsumerWidget {
  const EcranMesInformations({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider);
    return Scaffold(
      backgroundColor: CouleursCnx.fondEcran,
      body: Column(
        children: [
          Material(
            color: CouleursCnx.surface,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 56,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        'Mes informations',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fermer',
                      onPressed: () => context.canPop() ? context.pop() : context.go(Routes.profil),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: AffichageAsynchrone(
              formeChargement: FormeSquelette.fiche,
              valeur: utilisateur,
              surReessai: () => ref.invalidate(utilisateurConnecteProvider),
              contenu: (u) => u == null
                  ? const AffichageChargement(forme: FormeSquelette.fiche)
                  : _Formulaire(utilisateur: u),
            ),
          ),
        ],
      ),
    );
  }
}

class _Formulaire extends ConsumerStatefulWidget {
  const _Formulaire({required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  ConsumerState<_Formulaire> createState() => _FormulaireState();
}

class _FormulaireState extends ConsumerState<_Formulaire> {
  final _formulaire = GlobalKey<FormState>();
  late ValeursProfil _initiales = ValeursProfil.de(widget.utilisateur);
  late final _prenom = TextEditingController(text: _initiales.prenom);
  late final _nom = TextEditingController(text: _initiales.nom);
  late final _expertise = TextEditingController(text: _initiales.expertise);
  late final _description = TextEditingController(text: _initiales.description);
  late final _pays = TextEditingController(text: _initiales.pays);
  late final _fonction = TextEditingController(text: _initiales.fonction);
  late final _telephone = TextEditingController(text: _initiales.telephone);
  late final _organisation = TextEditingController(text: widget.utilisateur.organisation);
  late final _email = TextEditingController(text: widget.utilisateur.email);
  File? _photo;
  bool _enCours = false;
  Map<String, String> _erreurs = const {};

  List<TextEditingController> get _champs => [
    _prenom,
    _nom,
    _expertise,
    _description,
    _pays,
    _fonction,
    _telephone,
  ];

  ValeursProfil get _saisie => ValeursProfil(
    prenom: _prenom.text.trim(),
    nom: _nom.text.trim(),
    organisation: _initiales.organisation,
    expertise: _expertise.text.trim(),
    pays: _pays.text.trim(),
    fonction: _fonction.text.trim(),
    telephone: _telephone.text.trim(),
    description: _description.text.trim(),
  );

  bool get _estModifie => _photo != null || _saisie.differeDe(_initiales);

  @override
  void initState() {
    super.initState();
    for (final champ in _champs) {
      champ.addListener(_rafraichir);
    }
  }

  void _rafraichir() => setState(() {});

  @override
  void dispose() {
    for (final champ in [..._champs, _organisation, _email]) {
      champ.dispose();
    }
    super.dispose();
  }

  Future<void> _choisirPhoto() async {
    final choisis = await FilePicker.pickFiles(type: FileType.image);
    final chemin = choisis.isEmpty ? null : choisis.first.path;
    if (chemin == null || !mounted) return;
    // Recadrée comme sur WhatsApp avant d'être retenue.
    final recadree = await recadrerPhoto(context, File(chemin));
    if (recadree != null && mounted) setState(() => _photo = recadree);
  }

  Future<void> _enregistrer() async {
    if (!_formulaire.currentState!.validate()) return;
    final u = widget.utilisateur;
    final avant = ref.read(utilisateurConnecteProvider).value?.completionProfil;
    setState(() {
      _enCours = true;
      _erreurs = const {};
    });
    final resultat = await ref
        .read(depotProfilProvider)
        .modifierProfil(u.id, _saisie, photo: _photo, aUneEntreprise: u.entreprise != null);
    if (!mounted) return;
    switch (resultat) {
      case Succes():
        await ref.read(utilisateurConnecteProvider.notifier).recharger();
        if (!mounted) return;
        setState(() {
          _enCours = false;
          _initiales = _saisie;
          _photo = null;
        });
        afficherMessage(context, 'Profil mis à jour avec succès.');
        // Comme le site web : Linky fête le passage à 100 %, jamais un profil déjà complet.
        final apres = ref.read(utilisateurConnecteProvider).value?.completionProfil ?? 0;
        if (avant != null && avant < 100 && apres >= 100) await afficherProfilComplet(context);
      case Echec(erreur: ValidationException(:final erreursChamps, :final message)):
        setState(() {
          _enCours = false;
          _erreurs = erreursChamps;
        });
        afficherMessage(
          context,
          erreursChamps.isEmpty ? message : 'Veuillez corriger les champs signalés.',
          erreur: true,
        );
      case Echec(:final erreur):
        setState(() => _enCours = false);
        afficherMessage(context, erreur.message, erreur: true);
    }
  }

  String? _requis(String? valeur) => (valeur ?? '').trim().isEmpty ? 'Champ requis' : null;

  @override
  Widget build(BuildContext context) {
    final u = widget.utilisateur;
    return Column(
      children: [
        Expanded(
          child: Form(
            key: _formulaire,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Center(
                  child: _Photo(utilisateur: u, photo: _photo, surChoix: _choisirPhoto),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: CouleursCnx.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFEDEFF2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ChampTexte(
                              libelle: 'Prénom *',
                              controleur: _prenom,
                              erreur: _erreurs['first_name'],
                              validation: _requis,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ChampTexte(
                              libelle: 'Nom *',
                              controleur: _nom,
                              erreur: _erreurs['last_name'],
                              validation: _requis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Toujours grisée : un changement d'entreprise reste réservé à l'équipe CNX.
                      ChampTexte(
                        libelle: 'Organisation',
                        controleur: _organisation,
                        lectureSeule: true,
                      ),
                      const SizedBox(height: 14),
                      ChampTexte(
                        libelle: "Domaine d'expertise",
                        controleur: _expertise,
                        erreur: _erreurs['business_domain'],
                      ),
                      const SizedBox(height: 14),
                      ChampTexte(
                        libelle: 'Description',
                        controleur: _description,
                        lignes: 3,
                        erreur: _erreurs['description'],
                      ),
                      const SizedBox(height: 14),
                      ChampTexte(libelle: 'Pays', controleur: _pays, erreur: _erreurs['country']),
                      const SizedBox(height: 14),
                      ChampTexte(
                        libelle: 'Modérateur/Fonction *',
                        controleur: _fonction,
                        erreur: _erreurs['moderator'],
                        validation: _requis,
                      ),
                      const SizedBox(height: 14),
                      ChampTexte(
                        libelle: 'Numéro de téléphone',
                        controleur: _telephone,
                        typeClavier: TextInputType.phone,
                        erreur: _erreurs['phone'],
                      ),
                      const SizedBox(height: 14),
                      ChampTexte(libelle: 'Email', controleur: _email, lectureSeule: true),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        onPressed: () => ouvrirChangementMotDePasse(context),
                        icon: const Icon(Icons.lock_outline_rounded, size: 18),
                        label: const Text('Changer le mot de passe'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          foregroundColor: CouleursCnx.texte,
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // « Mettre à jour » collé en bas de l'écran, comme le site web sur mobile.
        Material(
          color: CouleursCnx.surface,
          elevation: 8,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: BoutonPrincipal(
                libelle: 'Mettre à jour',
                enChargement: _enCours,
                surAppui: _estModifie && !_enCours ? _enregistrer : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.utilisateur, required this.photo, required this.surChoix});

  final Utilisateur utilisateur;
  final File? photo;
  final VoidCallback surChoix;

  @override
  Widget build(BuildContext context) {
    final initiales = Text(
      FormatCnx.initiales(utilisateur.nomComplet),
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w500,
        color: CouleursCnx.texteAvatar,
      ),
    );
    final Widget image = photo != null
        ? Image.file(photo!, fit: BoxFit.cover)
        : utilisateur.photoUrl != null
        ? Image.network(
            utilisateur.photoUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Center(child: initiales),
          )
        : Center(child: initiales);
    return GestureDetector(
      onTap: surChoix,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 96,
            height: 96,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: CouleursCnx.fondAvatar,
              borderRadius: BorderRadius.circular(24),
            ),
            child: image,
          ),
          Positioned(
            right: -6,
            bottom: -6,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: CouleursCnx.primaire,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: const Icon(Icons.photo_camera_outlined, size: 17, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// Félicitations quand le profil atteint 100 % : Linky saute de joie.
Future<void> afficherProfilComplet(BuildContext context) => showDialog<void>(
  context: context,
  builder: (contexte) => Dialog(
    backgroundColor: Colors.white,
    insetPadding: const EdgeInsets.symmetric(horizontal: 28),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ImageLinky(
              ExpressionLinky.celebre,
              taille: 180,
              description: 'Linky saute de joie',
            ),
            const SizedBox(height: 6),
            const Text(
              'Bravo, votre profil est complet !',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF111928)),
            ),
            const SizedBox(height: 8),
            const Text(
              'Vos informations sont à jour : vos interlocuteurs CNX LINK savent désormais qui vous êtes.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, height: 1.5, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 18),
            BoutonPrincipal(libelle: 'Continuer', surAppui: () => Navigator.of(contexte).pop()),
          ],
        ),
      ),
    ),
  ),
);
