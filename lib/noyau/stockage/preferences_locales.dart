import 'package:shared_preferences/shared_preferences.dart';

// Réglages non sensibles gardés sur le téléphone (jamais de jeton ici).
class PreferencesLocales {
  const PreferencesLocales(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const _clePresentationVue = 'presentation_vue';
  static const _cleResterConnecte = 'rester_connecte';

  // Vrai une fois les écrans de présentation passés, pour ne plus les afficher.
  Future<bool> presentationVue() async => await _preferences.getBool(_clePresentationVue) ?? false;

  Future<void> marquerPresentationVue() => _preferences.setBool(_clePresentationVue, true);

  // Case « Rester connecté » de l'écran de connexion.
  Future<bool> resterConnecte() async => await _preferences.getBool(_cleResterConnecte) ?? true;

  Future<void> enregistrerResterConnecte(bool valeur) => _preferences.setBool(_cleResterConnecte, valeur);
}
