import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../composants/marque_landing.dart';
import '../../composants/messages.dart';
import '../../noyau/api/resultat.dart';
import '../../noyau/navigation/routes.dart';
import 'depot_authentification.dart';
import 'modeles_authentification.dart';
import 'style_acces.dart';
import 'validations.dart';

// Types d'organisation du formulaire. En cas d'échec, le champ est simplement masqué.
final _typesOrganisationProvider = FutureProvider.autoDispose<List<TypeOrganisation>>((ref) async {
  final resultat = await ref.read(depotAuthentificationProvider).typesOrganisation();
  return switch (resultat) {
    Succes(:final donnee) => donnee,
    Echec() => const <TypeOrganisation>[],
  };
});

// Demande d'accès, dans le style de la connexion : POST /access-requests.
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
    for (final controleur in [
      _prenom,
      _nom,
      _telephone,
      _email,
      _domaine,
      _organisation,
      _poste,
      _pays,
    ]) {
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

    return EcranAcces(
      sousCarte: const TexteSousCarte(
        "Chaque demande d'accès est validée par CNX 4.0 avant l'ouverture de votre compte CNX LINK.",
      ),
      surRetour: () => context.canPop() ? context.pop() : context.go(Routes.connexion),
      carte: CarteAcces(
        enfants: [
          const EnteteCarteAcces(
            titre: "Demande d'accès",
            texte:
                "Remplissez ce formulaire : l'équipe CNX étudie votre demande et vous envoie vos accès par e-mail.",
          ),
          const SizedBox(height: 8),
          Form(
            key: _formulaire,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Prénom et nom côte à côte pour raccourcir le formulaire.
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ChampAcces(
                        libelle: 'Prénom *',
                        controleur: _prenom,
                        actionClavier: TextInputAction.next,
                        erreur: _erreursChamps['first_name'],
                        validation: (v) => exigerTexte(v, 'Le prénom'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ChampAcces(
                        libelle: 'Nom *',
                        controleur: _nom,
                        actionClavier: TextInputAction.next,
                        erreur: _erreursChamps['last_name'],
                        validation: (v) => exigerTexte(v, 'Le nom'),
                      ),
                    ),
                  ],
                ),
                ..._champ(
                  ChampAcces(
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
                  ChampAcces(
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
                  ChampAcces(
                    libelle: "Domaine d'activité *",
                    indication: "Secteur d'activité de votre entreprise",
                    controleur: _domaine,
                    actionClavier: TextInputAction.next,
                    erreur: _erreursChamps['business_domain'],
                    validation: (v) => exigerTexte(v, "Le domaine d'activité"),
                  ),
                ),
                if (types.isNotEmpty)
                  ..._champ(
                    _SelecteurType(
                      types: types,
                      valeur: _type,
                      surChoix: (t) => setState(() => _type = t),
                    ),
                  ),
                if (!_estIndividu)
                  ..._champ(
                    ChampAcces(
                      libelle: 'Organisation',
                      indication: 'Nom de votre organisation',
                      controleur: _organisation,
                      actionClavier: TextInputAction.next,
                      erreur: _erreursChamps['organization_name'],
                    ),
                  ),
                ..._champ(
                  ChampAcces(
                    libelle: _estIndividu ? 'Métier' : 'Rôle',
                    indication: _estIndividu ? 'Votre métier' : 'Votre poste ou fonction',
                    controleur: _poste,
                    actionClavier: TextInputAction.next,
                    erreur: _erreursChamps['moderator'],
                  ),
                ),
                ..._champ(
                  ChampAcces(
                    libelle: 'Pays',
                    controleur: _pays,
                    actionClavier: TextInputAction.done,
                    erreur: _erreursChamps['country'],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (_erreur != null) ...[BandeauErreur(_erreur!), const SizedBox(height: 12)],
          BoutonMarque(libelle: 'Envoyer la demande', enChargement: _enCours, surAppui: _envoyer),
          const SizedBox(height: 20),
          const MentionLegale(),
        ],
      ),
    );
  }

  List<Widget> _champ(Widget champ) => [const SizedBox(height: 16), champ];
}

class _SelecteurType extends StatelessWidget {
  const _SelecteurType({required this.types, required this.valeur, required this.surChoix});

  final List<TypeOrganisation> types;
  final TypeOrganisation? valeur;
  final ValueChanged<TypeOrganisation?> surChoix;

  @override
  Widget build(BuildContext context) {
    return ChampAvecLibelle(
      libelle: "Type d'organisation",
      enfant: DropdownButtonFormField<TypeOrganisation>(
        initialValue: valeur,
        isExpanded: true,
        style: styleOutfit(taille: 15.5, couleur: CouleursMarque.encre),
        decoration: decorationAcces(indication: 'Choisir'),
        borderRadius: BorderRadius.circular(10),
        items: [for (final type in types) DropdownMenuItem(value: type, child: Text(type.titre))],
        onChanged: surChoix,
      ),
    );
  }
}
