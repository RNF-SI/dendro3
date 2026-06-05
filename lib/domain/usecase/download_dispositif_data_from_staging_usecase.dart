abstract class DownloadDispositifDataFromStagingUseCase {
  Future<void> execute(
    final int id,
    Function(double) onProgressUpdate,
  );
}
