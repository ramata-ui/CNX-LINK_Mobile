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

// « Mes informations » (inspiration « Edit Profile ») : en haut, le retour et
// « Mon profil » estompé ; dessous, une feuille blanche arrondie avec sa
// poignée, le titre centré, la photo, les champs doux à libellé au-dessus et
// icône grise (organisation et e-mail grisés), « Changer le mot de passe », puis
// le grand bouton « Mettre à jour », actif seulement après une modification.
// Mêmes champs que la page Mon profil du site web.
class EcranMesInformations extends ConsumerWidget {
  const EcranMesInformations({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(utilisateurConnecteProvider);
    void fermer() => context.canPop() ? context.pop() : context.go(Routes.profil);
    return Scaffold(
      backgroundColor: const Color(0xFFE9EDEB),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              child: Row(
                children: [
                  Material(
                    color: Colors.white.withValues(alpha: 0.7),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: fermer,
                      child: const SizedBox.square(
                        dimension: 44,
                        child: Icon(Icons.arrow_back_rounded, size: 21),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Mon profil',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8A92A6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                child: ColoredBox(
                  color: CouleursCnx.surface,
                  child: AffichageAsynchrone(
                    formeChargement: FormeSquelette.fiche,
                    valeur: utilisateur,
                    surReessai: () => ref.invalidate(utilisateurConnecteProvider),
                    contenu: (u) => u == null
                        ? const AffichageChargement(forme: FormeSquelette.fiche)
                        : _Formulaire(utilisateur: u),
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
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD5D9E0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Mes informations',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                Center(
                  child: _Photo(utilisateur: u, photo: _photo, surChoix: _choisirPhoto),
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ChampTexte(
                        libelle: 'Prénom *',
                        controleur: _prenom,
                        erreur: _erreurs['first_name'],
                        validation: _requis,
                        doux: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ChampTexte(
                        libelle: 'Nom *',
                        controleur: _nom,
                        erreur: _erreurs['last_name'],
                        validation: _requis,
                        doux: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Toujours grisée : un changement d'entreprise reste réservé à l'équipe CNX.
                ChampTexte(
                  libelle: 'Organisation',
                  controleur: _organisation,
                  lectureSeule: true,
                  doux: true,
                  iconeFin: Icons.apartment_rounded,
                ),
                const SizedBox(height: 16),
                ChampTexte(
                  libelle: 'Modérateur/Fonction *',
                  controleur: _fonction,
                  erreur: _erreurs['moderator'],
                  validation: _requis,
                  doux: true,
                  iconeFin: Icons.badge_outlined,
                ),
                const SizedBox(height: 16),
                ChampTexte(
                  libelle: "Domaine d'expertise",
                  controleur: _expertise,
                  erreur: _erreurs['business_domain'],
                  doux: true,
                  iconeFin: Icons.work_outline_rounded,
                ),
                const SizedBox(height: 16),
                ChampTexte(
                  libelle: 'Email',
                  controleur: _email,
                  lectureSeule: true,
                  doux: true,
                  iconeFin: Icons.mail_outline_rounded,
                ),
                const SizedBox(height: 16),
                ChampTexte(
                  libelle: 'Pays',
                  controleur: _pays,
                  erreur: _erreurs['country'],
                  doux: true,
                  iconeFin: Icons.place_outlined,
                ),
                const SizedBox(height: 16),
                ChampTexte(
                  libelle: 'Numéro de téléphone',
                  controleur: _telephone,
                  typeClavier: TextInputType.phone,
                  erreur: _erreurs['phone'],
                  doux: true,
                  iconeFin: Icons.phone_outlined,
                ),
                const SizedBox(height: 16),
                ChampTexte(
                  libelle: 'Description',
                  controleur: _description,
                  lignes: 3,
                  erreur: _erreurs['description'],
                  doux: true,
                ),
                const SizedBox(height: 16),
                _LigneMotDePasse(surAppui: () => ouvrirChangementMotDePasse(context)),
              ],
            ),
          ),
        ),
        // « Mettre à jour » en bas, en grande pilule dégradée verte.
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
            child: _BoutonMettreAJour(
              enCours: _enCours,
              surAppui: _estModifie && !_enCours ? _enregistrer : null,
            ),
          ),
        ),
      ],
    );
  }
}

// « Changer le mot de passe » présenté comme un champ : cadenas, libellé, flèche.
class _LigneMotDePasse extends StatelessWidget {
  const _LigneMotDePasse({required this.surAppui});

  final VoidCallback surAppui;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF7F9FA),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE8ECEF)),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: surAppui,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 20, color: CouleursCnx.primaire),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Changer le mot de passe',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA3AF)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoutonMettreAJour extends StatelessWidget {
  const _BoutonMettreAJour({required this.enCours, required this.surAppui});

  final bool enCours;
  final VoidCallback? surAppui;

  @override
  Widget build(BuildContext context) {
    final actif = surAppui != null;
    return Material(
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        height: 54,
        decoration: BoxDecoration(
          gradient: actif || enCours
              ? const LinearGradient(colors: [Color(0xFF3FA372), Color(0xFF1D7852)])
              : null,
          color: actif || enCours ? null : const Color(0xFFD5D9E0),
        ),
        child: InkWell(
          onTap: surAppui,
          child: Center(
            child: enCours
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text(
                    'Mettre à jour',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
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
