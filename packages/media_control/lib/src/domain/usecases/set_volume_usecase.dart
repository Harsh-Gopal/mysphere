import 'package:core/core.dart' as core;
import '../repositories/media_repository.dart';
import '../../exceptions/media_control_exceptions.dart';

/// Use case for setting media volume
class SetVolumeUseCase {
  const SetVolumeUseCase(this._repository);

  final MediaRepository _repository;

  /// Set volume on the current device (0.0 to 1.0)
  Future<void> call(double volume) async {
    try {
      // Validate volume range
      if (volume < 0.0 || volume > 1.0) {
        throw MediaControlException('Volume must be between 0.0 and 1.0, got: $volume');
      }

      core.AppLogger.debug('Setting volume to: $volume');
      
      await _repository.setVolume(volume);
      core.AppLogger.info('Volume set to $volume successfully');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to set volume', e, stackTrace);
      if (e is MediaControlException) {
        rethrow;
      }
      throw MediaControlException('Failed to set volume: $e', e);
    }
  }

  /// Set volume and sync to other devices
  Future<void> setVolumeAndSync(double volume) async {
    try {
      await call(volume);
      await _repository.syncMediaAction(
        core.MediaAction.setVolume,
        data: {'volume': volume},
      );
      core.AppLogger.info('Volume change synced to other devices');
    } catch (e, stackTrace) {
      core.AppLogger.error('Failed to set volume and sync', e, stackTrace);
      if (e is MediaControlException) {
        rethrow;
      }
      throw MediaControlException('Failed to set volume and sync: $e', e);
    }
  }
}