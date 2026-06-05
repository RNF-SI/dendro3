import 'package:dendro3/domain/repository/dispositifs_repository.dart';
import 'package:dendro3/domain/usecase/download_dispositif_data_from_staging_usecase.dart';

class DownloadDispositifDataFromStagingUseCaseImpl
    implements DownloadDispositifDataFromStagingUseCase {
  final DispositifsRepository _repository;

  const DownloadDispositifDataFromStagingUseCaseImpl(this._repository);

  @override
  Future<void> execute(
    final int id,
    Function(double) onProgressUpdate,
  ) {
    return _repository.downloadDispositifDataFromStaging(id, onProgressUpdate);
  }
}
