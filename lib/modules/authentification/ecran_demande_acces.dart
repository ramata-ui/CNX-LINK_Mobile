import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'style_sombre.dart';
import 'validations.dart';

// Types d'organisation du formulaire. En cas d'échec, le champ est simplement masqué.
final _typesOrganisationProvider = FutureProvider.autoDispose<List<TypeOrganisation>>((ref) async {
  final resultat = await ref.read(depotAuthentificationProvider).typesOrganisation();
  return switch (resultat) {
    Succes(:final donnee) => donnee,
    Echec() => const <TypeOrganisation>[],
  };
});

// Demande d'accès, dans le style sombre de la connexion : POST /access-requests.
// Champs repris du formulaire du site web, y compris le type d'organisation
// et le rôle, absents de la maquette.
class EcranDemandeAcces extends ConsumerStatefulWidget {
  const EcranDemandeAcces({super.key});

  @override
  ConsumerState<EcranDemandeAcces> createState() => _EcranDemandeAccesState();
}

class _EcranDemandeAccesState extends ConsumerState<EcranDemandeAcces> {
  final _formulaire = GlobalKey<FormState>();
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _telephone = TextEditingController();
  final _email = TextEditingController();
  final _domaine = TextEditingController();
  final _organisation = TextEditingController();
  final _poste = TextEditingController();
  final _pays = TextEditingController();
  TypeOrganisation? _type;
  bool _enCours = false;
  String? _erreur;
  Map<String, String> _erreursChamps = const {};

  @override
  void dispose() {
    for (final controleur in [_prenom, _nom, _telephone, _email, _domaine, _organisation, _poste, _pays]) {
      controleur.dispose();
    }
    super.dispose();
  }

  bool get _estIndividu => _type?.estIndividu ?? false;

  Future<void> _envoyer() async {
    if (!_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _enCours = true;
      _erreur = null;
      _erreursChamps = const {};
    });

    final demande = DemandeAcces(
      prenom: _prenom.text.trim(),
      nom: _nom.text.trim(),
      telephone: _telephone.text.trim(),
      email: _email.text.trim(),
      domaineActivite: _domaine.text.trim(),
      organisation: _estIndividu ? null : texteOuNul(_organisation.text),
      idTypeOrganisation: _type?.id,
      poste: texteOuNul(_poste.text),
      pays: texteOuNul(_pays.text),
    );
    final resultat = await ref.read(depotAuthentificationProvider).envoyerDemandeAcces(demande);
    if (!mounted) return;

    switch (resultat) {
      case Succes():
        afficherMessage(context, "Demande envoyée. L'équipe CNX vous contactera par e-mail.");
        context.canPop() ? context.pop() : context.go(Routes.connexion);
      case Echec(:final erreur):
        setState(() {
          _enCours = false;
          _erreur = erreur.message;
          if (erreur is ValidationException) _erreursChamps = erreur.erreursChamps;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = ref.watch(_typesOrganisationProvider).value ?? const <TypeOrganisation>[];

    return EcranSombre(
      enfant: Column(
        children: [
          Expanded(
            child: Form(
              key: _formulaire,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                children: [
                  BoutonRetourSombre(surAppui: () => context.canPop() ? context.pop() : context.go(Routes.connexion)),
                  const SizedBox(height: 8),
                  const LogoSombre(),
                  const SizedBox(height: 28),
                  const TitreSombre(
                    titre: "Demande d'accès",
                    texte: "Remplissez ce formulaire : l'équipe CNX étudie votre demande et vous envoie vos accès par e-mail.",
                  ),
                  const SizedBox(height: 10),
                  ..._champ(
                    ChampSombre(
                      libelle: 'Prénom *',
                      indication: 'Votre prénom',
                      controleur: _prenom,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['first_name'],
                      validation: (v) => exigerTexte(v, 'Le prénom'),
                    ),
                  ),
                  ..._champ(
                    ChampSombre(
                      libelle: 'Nom *',
                      indication: 'Votre nom',
                      controleur: _nom,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['last_name'],
                      validation: (v) => exigerTexte(v, 'Le nom'),
                    ),
                  ),
                  ..._champ(
                    ChampSombre(
                      libelle: 'Téléphone *',
                      indication: '+241 07 12 34 56',
                      controleur: _telephone,
                      typeClavier: TextInputType.phone,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['phone'],
                      validation: validerTelephone,
                    ),
                  ),
                  ..._champ(
                    ChampSombre(
                      libelle: 'E-mail *',
                      indication: 'prenom.nom@entreprise.com',
                      controleur: _email,
                      typeClavier: TextInputType.emailAddress,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['email'],
                      validation: validerEmail,
                    ),
                  ),
                  ..._champ(
                    ChampSombre(
                      libelle: "Domaine d'activité *",
                      indication: "Secteur d'activité de votre entreprise",
                      controleur: _domaine,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['business_domain'],
                      validation: (v) => exigerTexte(v, "Le domaine d'activité"),
                    ),
                  ),
                  if (types.isNotEmpty) ..._champ(_SelecteurType(types: types, valeur: _type, surChoix: (t) => setState(() => _type = t))),
                  if (!_estIndividu)
                    ..._champ(
                      ChampSombre(
                        libelle: 'Organisation',
                        indication: 'Nom de votre organisation',
                        controleur: _organisation,
                        actionClavier: TextInputAction.next,
                        erreur: _erreursChamps['organization_name'],
                      ),
                    ),
                  ..._champ(
                    ChampSombre(
                      libelle: _estIndividu ? 'Métier' : 'Rôle',
                      indication: _estIndividu ? 'Votre métier' : 'Votre poste ou fonction',
                      controleur: _poste,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['moderator'],
                    ),
                  ),
                  ..._champ(
                    ChampSombre(
                      libelle: 'Pays',
                      indication: 'Votre pays',
                      controleur: _pays,
                      actionClavier: TextInputAction.done,
                      erreur: _erreursChamps['country'],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    "Chaque demande d'accès est validée par CNX 4.0 avant l'ouverture de votre compte CNX LINK.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: CouleursSombres.texteDiscret, fontSize: 12.5, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          // Bouton d'envoi fixé en bas, sur une bande légèrement plus sombre.
          Container(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
            decoration: const BoxDecoration(
              color: Color(0xE60B111C),
              border: Border(top: BorderSide(color: CouleursSombres.bordureChamp)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 10)],
                BoutonDegrade(libelle: 'Envoyer la demande', enChargement: _enCours, surAppui: _envoyer),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _champ(Widget champ) => [const SizedBox(height: 14), champ];
}

class _SelecteurType extends StatelessWidget {
  const _SelecteurType({required this.types, required this.valeur, required this.surChoix});

  final List<TypeOrganisation> types;
  final TypeOrganisation? valeur;
  final ValueChanged<TypeOrganisation?> surChoix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LibelleSombre("Type d'organisation"),
        DropdownButtonFormField<TypeOrganisation>(
          initialValue: valeur,
          isExpanded: true,
          hint: const Text('Choisir un type', style: TextStyle(color: Color(0xFF8D97A5), fontSize: 15)),
          dropdownColor: const Color(0xFF1F2937),
          iconEnabledColor: CouleursSombres.texteDiscret,
          style: const TextStyle(color: Colors.white, fontSize: 15),
          decoration: decorationSombre(),
          borderRadius: BorderRadius.circular(12),
          items: [for (final type in types) DropdownMenuItem(value: type, child: Text(type.titre))],
          onChanged: surChoix,
        ),
      ],
    );
  }
}
