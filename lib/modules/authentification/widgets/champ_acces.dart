import 'package:flutter/material.dart';

import '../../../composants/marque_landing.dart';

abstract final class CouleursErreurAcces {
  static const erreur = Color(0xFFB42318);
}

// Libellé de champ : petites capitales ardoise, au-dessus du champ.
class LibelleChamp extends StatelessWidget {
  const LibelleChamp(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte.toUpperCase(),
      style: styleOutfit(
        taille: 11.5,
        graisse: 600,
        couleur: CouleursMarque.ardoise,
        espacement: 0.92,
      ),
    );
  }
}

// Libellé puis champ (demande d'accès).
class ChampAvecLibelle extends StatelessWidget {
  const ChampAvecLibelle({super.key, required this.libelle, required this.enfant});

  final String libelle;
  final Widget enfant;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [LibelleChamp(libelle), const SizedBox(height: 8), enfant],
    );
  }
}

OutlineInputBorder _bordure(Color couleur, double epaisseur) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(14),
  borderSide: BorderSide(color: couleur, width: epaisseur),
);

// Décoration du champ : bordure grise, verte au focus, rouge en erreur ;
// avec `icone`, un petit carré menthe porte l'icône à gauche.
InputDecoration decorationAcces({
  String? indication,
  Widget? suffixe,
  String? erreur,
  IconData? icone,
}) {
  return InputDecoration(
    hintText: indication,
    hintStyle: styleOutfit(couleur: CouleursMarque.indication),
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
    prefixIcon: icone == null ? null : _CarreIcone(icone),
    prefixIconConstraints: const BoxConstraints(),
    suffixIcon: suffixe,
    errorText: erreur,
    errorMaxLines: 3,
    enabledBorder: _bordure(CouleursMarque.bordureChamp, 1.2),
    focusedBorder: _bordure(CouleursMarque.vertCnx, 2),
    errorBorder: _bordure(CouleursErreurAcces.erreur, 1.5),
    focusedErrorBorder: _bordure(CouleursErreurAcces.erreur, 2),
    errorStyle: styleOutfit(taille: 12.5, couleur: CouleursErreurAcces.erreur),
  );
}

class _CarreIcone extends StatelessWidget {
  const _CarreIcone(this.icone);

  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 10),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: const Color(0xFFE3F1EA),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icone, size: 17, color: CouleursMarque.vertCnx),
      ),
    );
  }
}

// Champ des écrans d'accès. Avec `icone` : sans libellé au-dessus, le libellé
// sert d'indication dans le champ. Œil vert pour afficher le mot de passe.
class ChampAcces extends StatefulWidget {
  const ChampAcces({
    super.key,
    required this.libelle,
    required this.controleur,
    this.icone,
    this.indication,
    this.motDePasse = false,
    this.typeClavier,
    this.actionClavier,
    this.autofill,
    this.validation,
    this.surValidation,
    this.erreur,
  });

  final String libelle;
  final TextEditingController controleur;
  final IconData? icone;
  final String? indication;
  final bool motDePasse;
  final TextInputType? typeClavier;
  final TextInputAction? actionClavier;
  final Iterable<String>? autofill;
  final FormFieldValidator<String>? validation;
  final ValueChanged<String>? surValidation;

  // Erreur renvoyée par le serveur pour ce champ.
  final String? erreur;

  @override
  State<ChampAcces> createState() => _ChampAccesState();
}

class _ChampAccesState extends State<ChampAcces> {
  bool _masque = true;

  Widget? get _oeil => widget.motDePasse
      ? IconButton(
          tooltip: _masque ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
          onPressed: () => setState(() => _masque = !_masque),
          icon: Icon(
            _masque ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 20,
            color: CouleursMarque.vertCnx,
          ),
        )
      : null;

  @override
  Widget build(BuildContext context) {
    final avecIcone = widget.icone != null;
    final indication = avecIcone
        ? widget.libelle
        : widget.indication ?? (widget.motDePasse ? '••••••••' : null);
    final champ = TextFormField(
      controller: widget.controleur,
      obscureText: widget.motDePasse && _masque,
      keyboardType: widget.typeClavier,
      textInputAction: widget.actionClavier,
      autofillHints: widget.autofill,
      validator: widget.validation,
      onFieldSubmitted: widget.surValidation,
      cursorColor: CouleursMarque.vertCnx,
      style: styleOutfit(taille: 15.5, couleur: CouleursMarque.encre),
      decoration: decorationAcces(
        indication: indication,
        erreur: widget.erreur,
        icone: widget.icone,
        suffixe: _oeil,
      ),
    );
    return avecIcone ? champ : ChampAvecLibelle(libelle: widget.libelle, enfant: champ);
  }
}
