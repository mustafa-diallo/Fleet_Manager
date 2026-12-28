/// Erreur prévue, dont le message peut être montré tel quel à l'utilisateur.
class ErreurMetier implements Exception {
  const ErreurMetier(this.message);

  final String message;

  @override
  String toString() => message;
}

/// L'utilisateur connecté n'a pas le droit d'effectuer l'action demandée.
class AccesRefuse extends ErreurMetier {
  const AccesRefuse([super.message = "Vous n'avez pas le droit d'effectuer cette action."]);
}

/// Le service distant n'a pas pu être joint.
class ErreurReseau extends ErreurMetier {
  const ErreurReseau([
    super.message = 'Connexion impossible. Vérifiez votre accès à Internet puis réessayez.',
  ]);
}

/// Traduit n'importe quelle erreur en une phrase lisible.
String messageErreur(Object erreur) {
  if (erreur is ErreurMetier) return erreur.message;
  return 'Une erreur inattendue est survenue. Réessayez.';
}
