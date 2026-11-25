import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Seul endroit où les jetons de session sont lus et écrits
// (Keystore sur Android, Keychain sur iOS).
class StockageSecurise {
  const StockageSecurise([FlutterSecureStorage? stockage])
    : _stockage = stockage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _stockage;

  static const _cleJeton = 'jeton_acces';
  static const _cleJetonRenouvellement = 'jeton_renouvellement';

  Future<String?> lireJeton() => _stockage.read(key: _cleJeton);

  Future<String?> lireJetonRenouvellement() => _stockage.read(key: _cleJetonRenouvellement);

  // Enregistre la paire renvoyée par /login, /login/two-factor-challenge ou /refresh.
  Future<void> enregistrerSession({
    required String jeton,
    required String jetonRenouvellement,
  }) async {
    await _stockage.write(key: _cleJeton, value: jeton);
    await _stockage.write(key: _cleJetonRenouvellement, value: jetonRenouvellement);
  }

  Future<void> effacerSession() async {
    await _stockage.delete(key: _cleJeton);
    await _stockage.delete(key: _cleJetonRenouvellement);
  }
}
