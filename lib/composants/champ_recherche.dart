import 'package:flutter/material.dart';

// Champ de recherche commun : loupe à gauche, croix « Effacer » dès qu'un
// texte est saisi. Le parent garde le contrôleur et réagit aux changements.
class ChampRecherche extends StatelessWidget {
  const ChampRecherche({
    super.key,
    required this.controleur,
    required this.indication,
    required this.surChangement,
  });

  final TextEditingController controleur;
  final String indication;
  final ValueChanged<String> surChangement;

  void _effacer() {
    controleur.clear();
    surChangement('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controleur,
      onChanged: surChangement,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: indication,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controleur,
          builder: (_, valeur, _) => valeur.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Effacer',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _effacer,
                ),
        ),
      ),
    );
  }
}
