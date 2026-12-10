import 'package:flutter_riverpod/flutter_riverpod.dart';

// Vrai quand un dossier est ouvert dans l'onglet Documents : la barre du bas
// disparaît et le glissement vers les onglets voisins est coupé.
class DossierDocumentsOuvert extends Notifier<bool> {
  @override
  bool build() => false;

  void definir(bool ouvert) {
    if (state != ouvert) state = ouvert;
  }
}

final dossierDocumentsOuvertProvider = NotifierProvider<DossierDocumentsOuvert, bool>(
  DossierDocumentsOuvert.new,
);
