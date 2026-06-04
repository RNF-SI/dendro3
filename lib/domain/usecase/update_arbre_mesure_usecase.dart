import 'package:dendro3/domain/model/arbreMesure.dart';

/// Met à jour UNIQUEMENT une mesure d'arbre (sans toucher à l'arbre partagé).
/// Utilisé notamment pour renseigner la coupe sur la mesure d'un cycle précédent.
abstract class UpdateArbreMesureUseCase {
  Future<ArbreMesure> execute(ArbreMesure arbreMesure);
}
