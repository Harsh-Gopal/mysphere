import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/media_state.dart';
import '../repositories/media_repository.dart';
import '../use_cases/media_control_use_case.dart';

// Repository provider - will be overridden by platform-specific implementations
final mediaRepositoryProvider = Provider<MediaRepository>((ref) {
  throw UnimplementedError('MediaRepository must be provided by platform implementation');
});

// Use case provider
final mediaControlUseCaseProvider = Provider<MediaControlUseCase>((ref) {
  final repository = ref.watch(mediaRepositoryProvider);
  return MediaControlUseCase(repository);
});

// Media state stream provider
final mediaStateProvider = StreamProvider<MediaState>((ref) {
  final useCase = ref.watch(mediaControlUseCaseProvider);
  return useCase.mediaStateStream;
});

// Current media state provider (synchronous)
final currentMediaStateProvider = Provider<MediaState>((ref) {
  final useCase = ref.watch(mediaControlUseCaseProvider);
  return useCase.currentState;
});