import 'package:flutter/material.dart';

import '../noyau/theme/couleurs.dart';

// Champ de formulaire avec son libellé au-dessus, comme sur les maquettes.
// Pour un mot de passe, un bouton œil permet d'afficher la saisie.
class ChampTexte extends StatefulWidget {
  const ChampTexte({
    super.key,
    required this.libelle,
    this.controleur,
    this.indication,
    this.motDePasse = false,
    this.typeClavier,
    this.actionClavier,
    this.validation,
    this.erreur,
    this.lignes = 1,
    this.autofill,
    this.surValidation,
    this.lectureSeule = false,
  });

  final String libelle;
  final TextEditingController? controleur;
  final String? indication;
  final bool motDePasse;
  final TextInputType? typeClavier;
  final TextInputAction? actionClavier;
  final String? Function(String?)? validation;

  // Erreur renvoyée par l'API pour ce champ (réponse 422).
  final String? erreur;
  final int lignes;
  final Iterable<String>? autofill;
  final ValueChanged<String>? surValidation;

  // Champ grisé et non modifiable (e-mail, organisation dans « Mes informations »).
  final bool lectureSeule;

  @override
  State<ChampTexte> createState() => _ChampTexteState();
}

class _ChampTexteState extends State<ChampTexte> {
  late bool _masque = widget.motDePasse;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.libelle,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: CouleursCnx.texteCorps,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controleur,
          obscureText: _masque,
          keyboardType: widget.typeClavier,
          textInputAction: widget.actionClavier,
          validator: widget.validation,
          maxLines: widget.motDePasse ? 1 : widget.lignes,
          autofillHints: widget.autofill,
          onFieldSubmitted: widget.surValidation,
          enabled: !widget.lectureSeule,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: widget.indication,
            filled: widget.lectureSeule ? true : null,
            fillColor: widget.lectureSeule ? const Color(0xFFF4F6F5) : null,
            errorText: widget.erreur,
            suffixIcon: widget.motDePasse
                ? IconButton(
                    tooltip: _masque ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                    icon: Icon(
                      _masque ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _masque = !_masque),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
