import 'package:core/core.dart';
import '../entities/media_state.dart';
import '../repositories/media_repository.dart';
import '../../exceptions/media_control_exceptions.dart';

/// Use case for skipping to previous track
class PreviousTrackUseCase {
  const PreviousTrackUseCase(this._repository);

  final MediaRepository _repository;

  /// Skip to previous track on the current device
  Future<void> call() async {
    try {
      AppLogger.debug('Skipping to previous track');
      
      await _repository.previous();
      AppLogger.info('Skipped to previous track successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to skip to previous track', e, stackTrace);
      throw MediaControlException('Failed to skip to previous track: $e', e);
    }
  }

  /// Skip to previous track and sync to other devices
  Future<void> previousAndSync() async {
    try {
      await call();
      await _repository.syncMediaAction(MediaAction.previous);
      AppLogger.info('Previous track action synced to other devices');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to skip to previous track and sync', e, stackTrace);
      throw MediaControlException('Failed to skip to previous track and sync: $e', e);
    }
  }
}