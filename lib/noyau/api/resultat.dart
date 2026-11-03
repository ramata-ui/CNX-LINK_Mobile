// Type de retour des dépôts : un succès avec sa donnée, ou un échec typé.
// Aucune exception brute ne doit remonter jusqu'aux écrans.
sealed class Resultat<T> {
  const Resultat();
}

final class Succes<T> extends Resultat<T> {
  const Succes(this.donnee);

  final T donnee;
}

final class Echec<T> extends Resultat<T> {
  const Echec(this.erreur);

  final ExceptionCnx erreur;
}

// Erreurs métier : chaque message peut être affiché tel quel à l'utilisateur.
sealed class ExceptionCnx implements Exception {
  const ExceptionCnx(this.message);

  final String message;

  @override
  String toString() => message;
}

final class DelaiDepasseException extends ExceptionCnx {
  const DelaiDepasseException() : super('Le serveur met trop de temps à répondre.');
}

final class SansConnexionException extends ExceptionCnx {
  const SansConnexionException() : super('Pas de connexion internet.');
}

final class NonAutoriseException extends ExceptionCnx {
  const NonAutoriseException([super.message = 'Session expirée, reconnectez-vous.']);
}

final class AccesRefuseException extends ExceptionCnx {
  const AccesRefuseException([super.message = "Vous n'avez pas accès à cette fonctionnalité."]);
}

final class IntrouvableException extends ExceptionCnx {
  const IntrouvableException([super.message = 'Ressource introuvable.']);
}

// Erreur 422 de Laravel : un message global et les erreurs par champ.
final class ValidationException extends ExceptionCnx {
  const ValidationException(super.message, [this.erreursChamps = const {}]);

  final Map<String, String> erreursChamps;
}

final class ServeurException extends ExceptionCnx {
  const ServeurException([super.message = 'Le serveur a rencontré une erreur. Réessayez plus tard.']);
}

extension DeballerResultat<T> on Resultat<T> {
  // Renvoie la donnée ou relance l'erreur, pour qu'un AsyncNotifier la capture.
  T deballer() => switch (this) {
        Succes<T>(:final donnee) => donnee,
        Echec<T>(:final erreur) => throw erreur,
      };
}
