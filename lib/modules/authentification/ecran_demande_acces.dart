import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/boutons.dart';
import '../../composants/champ_texte.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import '../../noyau/theme/couleurs.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'validations.dart';

// Types d'organisation du formulaire. En cas d'échec, le champ est simplement masqué.
final _typesOrganisationProvider = FutureProvider.autoDispose<List<TypeOrganisation>>((ref) async {
  final resultat = await ref.read(depotAuthentificationProvider).typesOrganisation();
  return switch (resultat) {
    Succes(:final donnee) => donnee,
    Echec() => const <TypeOrganisation>[],
  };
});

// Demande d'accès (maquette « Demander un accès ») : POST /access-requests.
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

    return Scaffold(
      backgroundColor: CouleursCnx.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Demander un accès', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  ),
                  TextButton(
                    onPressed: () => context.canPop() ? context.pop() : context.go(Routes.connexion),
                    style: TextButton.styleFrom(foregroundColor: CouleursCnx.primaire),
                    child: const Text('Fermer', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formulaire,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    const Text(
                      "Remplissez ce formulaire : l'équipe CNX étudie votre demande et vous envoie vos accès par e-mail.",
                      style: TextStyle(fontSize: 14, height: 1.4, color: CouleursCnx.texteSecondaire),
                    ),
                    ..._champ(ChampTexte(
                      libelle: 'Prénom *',
                      indication: 'Votre prénom',
                      controleur: _prenom,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['first_name'],
                      validation: (v) => exigerTexte(v, 'Le prénom'),
                    )),
                    ..._champ(ChampTexte(
                      libelle: 'Nom *',
                      indication: 'Votre nom',
                      controleur: _nom,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['last_name'],
                      validation: (v) => exigerTexte(v, 'Le nom'),
                    )),
                    ..._champ(ChampTexte(
                      libelle: 'Téléphone *',
                      indication: '+241 07 12 34 56',
                      controleur: _telephone,
                      typeClavier: TextInputType.phone,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['phone'],
                      validation: validerTelephone,
                    )),
                    ..._champ(ChampTexte(
                      libelle: 'E-mail *',
                      indication: 'prenom.nom@entreprise.com',
                      controleur: _email,
                      typeClavier: TextInputType.emailAddress,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['email'],
                      validation: validerEmail,
                    )),
                    ..._champ(ChampTexte(
                      libelle: "Domaine d'activité *",
                      indication: "Secteur d'activité de votre entreprise",
                      controleur: _domaine,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['business_domain'],
                      validation: (v) => exigerTexte(v, "Le domaine d'activité"),
                    )),
                    if (types.isNotEmpty) ..._champ(_SelecteurType(types: types, valeur: _type, surChoix: (t) => setState(() => _type = t))),
                    if (!_estIndividu)
                      ..._champ(ChampTexte(
                        libelle: 'Organisation',
                        indication: 'Nom de votre organisation',
                        controleur: _organisation,
                        actionClavier: TextInputAction.next,
                        erreur: _erreursChamps['organization_name'],
                      )),
                    ..._champ(ChampTexte(
                      libelle: _estIndividu ? 'Métier' : 'Rôle',
                      indication: _estIndividu ? 'Votre métier' : 'Votre poste ou fonction',
                      controleur: _poste,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['moderator'],
                    )),
                    ..._champ(ChampTexte(
                      libelle: 'Pays',
                      indication: 'Votre pays',
                      controleur: _pays,
                      actionClavier: TextInputAction.done,
                      erreur: _erreursChamps['country'],
                    )),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: CouleursCnx.bordure))),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 10)],
                  BoutonPrincipal(libelle: 'Envoyer la demande', enChargement: _enCours, surAppui: _envoyer),
                ],
              ),
            ),
          ],
        ),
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
        const Text(
          "Type d'organisation",
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CouleursCnx.texteCorps),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<TypeOrganisation>(
          initialValue: valeur,
          isExpanded: true,
          hint: const Text('Choisir un type'),
          borderRadius: BorderRadius.circular(12),
          items: [for (final type in types) DropdownMenuItem(value: type, child: Text(type.titre))],
          onChanged: surChoix,
        ),
      ],
    );
  }
}
