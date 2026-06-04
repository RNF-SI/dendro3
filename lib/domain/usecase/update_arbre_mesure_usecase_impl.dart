import 'package:dendro3/domain/model/arbreMesure.dart';
import 'package:dendro3/domain/repository/arbres_mesures_repository.dart';
import 'package:dendro3/domain/usecase/update_arbre_mesure_usecase.dart';

class UpdateArbreMesureUseCaseImpl implements UpdateArbreMesureUseCase {
  final ArbresMesuresRepository _arbresMesuresRepository;

  const UpdateArbreMesureUseCaseImpl(this._arbresMesuresRepository);

  @override
  Future<ArbreMesure> execute(ArbreMesure m) async {
    return _arbresMesuresRepository.updateArbreMesure(
      m.idArbreMesure,
      m.idArbre,
      m.idCycle,
      m.diametre1,
      m.diametre2,
      m.type,
      m.hauteurTotale,
      m.hauteurBranche,
      m.stadeDurete,
      m.stadeEcorce,
      m.liane,
      m.diametreLiane,
      m.coupe,
      m.limite,
      m.idNomenclatureCodeSanitaire,
      m.codeEcolo,
      m.refCodeEcolo ?? '2018',
      m.ratioHauteur,
      m.observation,
    );
  }
}
