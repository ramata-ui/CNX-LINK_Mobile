import 'package:flutter/material.dart';

import '../../noyau/theme/couleurs.dart';
import 'modeles_rendez_vous.dart';

typedef ChoixInvite = ({int? idUtilisateur, String? email, String? nom});

final _formeEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

// Inviter quelqu'un pendant la réunion, comme le site : un compte de
// l'annuaire (membres du cabinet seulement pour un rendez-vous interne), ou
// l'e-mail d'un invité externe avec son nom. La personne est notifiée et peut
// rejoindre depuis son rendez-vous.
Future<ChoixInvite?> choisirInviteVisio(
  BuildContext context, {
  required List<PersonneAnnuaire> personnes,
  required bool emailExterneAutorise,
}) => showModalBottomSheet<ChoixInvite>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: CouleursCnx.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.8,
    child: _FeuilleInvitation(personnes: personnes, emailExterneAutorise: emailExterneAutorise),
  ),
);

class _FeuilleInvitation extends StatefulWidget {
  const _FeuilleInvitation({required this.personnes, required this.emailExterneAutorise});

  final List<PersonneAnnuaire> personnes;
  final bool emailExterneAutorise;

  @override
  State<_FeuilleInvitation> createState() => _FeuilleInvitationState();
}

class _FeuilleInvitationState extends State<_FeuilleInvitation> {
  final _recherche = TextEditingController();
  final _nomExterne = TextEditingController();

  @override
  void dispose() {
    _recherche.dispose();
    _nomExterne.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texte = _recherche.text.trim().toLowerCase();
    final trouves = widget.personnes
        .where((p) => texte.isEmpty || '${p.nom} ${p.email}'.toLowerCase().contains(texte))
        .take(40)
        .toList();
    final emailExterne =
        widget.emailExterneAutorise &&
        _formeEmail.hasMatch(texte) &&
        !widget.personnes.any((p) => p.email.toLowerCase() == texte);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 4),
            child: Text(
              'Ajouter un participant',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'La personne est notifiée et peut rejoindre la salle depuis son rendez-vous.',
              style: TextStyle(fontSize: 12.5, color: CouleursCnx.texteSecondaire),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _recherche,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: widget.emailExterneAutorise
                    ? "Nom, ou e-mail d'un invité externe…"
                    : 'Rechercher un membre du cabinet…',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: const Color(0xFFF1F3F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (emailExterne)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nomExterne,
                      decoration: const InputDecoration(
                        labelText: 'Nom de l’invité (facultatif)',
                        isDense: true,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop<ChoixInvite>(context, (
                      idUtilisateur: null,
                      email: _recherche.text.trim(),
                      nom: _nomExterne.text.trim().isEmpty ? null : _nomExterne.text.trim(),
                    )),
                    style: FilledButton.styleFrom(backgroundColor: CouleursCnx.primaire),
                    child: const Text('Inviter'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: trouves.isEmpty
                ? const Center(
                    child: Text(
                      'Aucune personne trouvée.',
                      style: TextStyle(color: CouleursCnx.texteSecondaire),
                    ),
                  )
                : ListView.builder(
                    itemCount: trouves.length,
                    itemBuilder: (_, i) {
                      final p = trouves[i];
                      return ListTile(
                        leading: const Icon(Icons.person_outline_rounded),
                        title: Text(p.nom),
                        subtitle: p.email.isEmpty ? null : Text(p.email),
                        onTap: () => Navigator.pop<ChoixInvite>(context, (
                          idUtilisateur: p.id,
                          email: null,
                          nom: null,
                        )),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
