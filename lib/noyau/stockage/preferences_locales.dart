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

  Future<void> enregistrerResterConnecte(bool valeur) =>
      _preferences.setBool(_cleResterConnecte, valeur);

  // Documents CNX Brand mis en avant déjà ouverts, par utilisateur : le badge
  // « Nouveau » disparaît dès l'ouverture, comme sur le site web.
  Future<Set<int>> documentsBrandVus(int idUtilisateur) async {
    final ids = await _preferences.getStringList('cnx_brand_vus_$idUtilisateur') ?? const [];
    return {for (final id in ids) ?int.tryParse(id)};
  }

  Future<void> enregistrerDocumentsBrandVus(int idUtilisateur, Set<int> ids) =>
      _preferences.setStringList('cnx_brand_vus_$idUtilisateur', [for (final id in ids) '$id']);

  // Dernière synchronisation Google Agenda, par utilisateur, comme le site web
  // qui la garde dans le navigateur.
  Future<DateTime?> derniereSynchroGoogle(int idUtilisateur) async {
    final valeur = await _preferences.getString('cnx_gcal_last_sync_$idUtilisateur');
    return valeur == null ? null : DateTime.tryParse(valeur);
  }

  Future<void> enregistrerSynchroGoogle(int idUtilisateur, DateTime moment) =>
      _preferences.setString('cnx_gcal_last_sync_$idUtilisateur', moment.toIso8601String());

  String _cleVideoAnnonceVue(int idUtilisateur, int idAnnonce) =>
      'annonce_video_vue_${idUtilisateur}_$idAnnonce';

  Future<bool> videoAnnonceVue(int idUtilisateur, int idAnnonce) async =>
      await _preferences.getBool(_cleVideoAnnonceVue(idUtilisateur, idAnnonce)) ?? false;

  String _cleVideoAnnonceIgnoree(int idUtilisateur, int idAnnonce) =>
      'annonce_video_ignoree_${idUtilisateur}_$idAnnonce';

  Future<void> marquerVideoAnnonceVue(int idUtilisateur, int idAnnonce) async {
    await _preferences.setBool(_cleVideoAnnonceVue(idUtilisateur, idAnnonce), true);
    await _preferences.remove(_cleVideoAnnonceIgnoree(idUtilisateur, idAnnonce));
  }

  Future<bool> videoAnnonceIgnoree(int idUtilisateur, int idAnnonce) async =>
      await _preferences.getBool(_cleVideoAnnonceIgnoree(idUtilisateur, idAnnonce)) ?? false;

  Future<void> marquerVideoAnnonceIgnoree(int idUtilisateur, int idAnnonce) =>
      _preferences.setBool(_cleVideoAnnonceIgnoree(idUtilisateur, idAnnonce), true);
}
