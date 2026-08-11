import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_control/media_control.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        mediaRepositoryProvider.overrideWith(
          (ref) => ref.watch(bridgeMediaRepositoryProvider),
        ),
      ],
      child: const MySphereApp(),
    ),
  );
}

/// Main application widget for MySphere desktop app
class MySphereApp extends StatelessWidget {
  /// Creates a MySphere app instance
  const MySphereApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MediaControlScreen(),
    );
  }
}

/// Enhanced media control screen for desktop with responsive UI components
class MediaControlScreen extends ConsumerWidget {
  /// Creates a media control screen instance
  const MediaControlScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mediaStateAsync = ref.watch(mediaStateProvider);
    final mediaUseCase = ref.watch(mediaControlUseCaseProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('MySphere Media Control'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Current track info with artwork and progress
              mediaStateAsync.when(
                data: _buildTrackInfo,
                loading: _buildLoadingState,
                error: (error, stack) => _buildErrorState(error.toString()),
              ),

              const SizedBox(height: 32),

              // Media controls
              _buildMediaControls(context, ref, mediaUseCase),

              const SizedBox(height: 24),

              // Volume control with percentage display
              mediaStateAsync.when(
                data: (state) => _buildVolumeControl(state, mediaUseCase),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),

              const SizedBox(height: 32),

              // Track selection
              _buildTrackSelection(ref),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds enhanced track info with artwork placeholder and real-time progress
  /// Requirements: 5.1, 5.2, 5.5
  Widget _buildTrackInfo(MediaState state) {
    final track = state.currentTrack;
    
    // Empty state handling - Requirement 5.5
    if (track == null) {
      return _buildEmptyState();
    }

    return Container(
      constraints: const BoxConstraints(maxWidth: 600),
      child: Column(
        children: [
          // Enhanced artwork placeholder - Requirement 5.1
          _buildArtworkPlaceholder(track),
          
          const SizedBox(height: 24),
          
          // Track information display - Requirement 5.1
          _buildTrackDetails(track),
          
          const SizedBox(height: 24),
          
          // Real-time progress bar - Requirement 5.2
          _buildProgressBar(state),
        ],
      ),
    );
  }

  /// Builds artwork placeholder with enhanced styling for desktop
  Widget _buildArtworkPlaceholder(MediaTrack track) {
    return Container(
      width: 240,
      height: 240,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.deepPurple.shade300,
            Colors.deepPurple.shade600,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Icon(
        Icons.music_note,
        size: 80,
        color: Colors.white,
      ),
    );
  }

  /// Builds track details with title, artist, and album for desktop
  Widget _buildTrackDetails(MediaTrack track) {
    return Column(
      children: [
        Text(
          track.title,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        
        const SizedBox(height: 8),
        
        Text(
          track.artist,
          style: TextStyle(
            fontSize: 20,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        
        if (track.album != null) ...[
          const SizedBox(height: 4),
          Text(
            track.album!,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  /// Builds real-time progress bar with live position updates for desktop
  Widget _buildProgressBar(MediaState state) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Interactive progress slider
          Consumer(
            builder: (context, ref, child) => SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
              ),
              child: Slider(
                value: state.duration.inMilliseconds > 0
                    ? (state.position.inMilliseconds / 
                       state.duration.inMilliseconds).clamp(0.0, 1.0)
                    : 0,
                onChanged: (value) {
                  final newPosition = Duration(
                    milliseconds: 
                        (value * state.duration.inMilliseconds).round(),
                  );
                  ref.read(mediaControlUseCaseProvider).seek(newPosition);
                },
              ),
            ),
          ),
          
          // Time display
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDuration(state.position),
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                Text(
                  _formatDuration(state.duration),
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds empty state when no track is selected - Requirement 5.5
  Widget _buildEmptyState() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 600),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.music_note_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'No track selected',
            style: TextStyle(
              fontSize: 24,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Pick a sample track from the list below to start playing',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Builds loading state with shimmer effect - Requirement 5.6
  Widget _buildLoadingState() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 600),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Shimmer effect for artwork
          Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
          const SizedBox(height: 24),
          // Shimmer effect for text
          Container(
            width: 300,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 200,
            height: 20,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds error state with retry option - Requirement 5.7
  Widget _buildErrorState(String error) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 600),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red.shade400,
          ),
          const SizedBox(height: 24),
          Text(
            'Error loading media',
            style: TextStyle(
              fontSize: 24,
              color: Colors.red.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            error,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              // Trigger a refresh of the media state
              // This will cause the provider to re-initialize
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds responsive media control buttons - Requirement 5.3
  Widget _buildMediaControls(
    BuildContext context,
    WidgetRef ref,
    MediaControlUseCase useCase,
  ) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 500),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Consumer(
        builder: (context, ref, child) {
          final mediaStateAsync = ref.watch(mediaStateProvider);
          return mediaStateAsync.when(
            data: (state) => _buildControlButtons(context, state, useCase),
            loading: () => _buildControlButtonsLoading(),
            error: (_, __) => _buildControlButtonsError(context, useCase),
          );
        },
      ),
    );
  }

  /// Builds control buttons for normal state
  Widget _buildControlButtons(
    BuildContext context,
    MediaState state,
    MediaControlUseCase useCase,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Previous button
        _buildControlButton(
          icon: Icons.skip_previous,
          onPressed: state.hasPreviousTrack ? () => useCase.previous() : null,
          size: 48,
        ),
        
        // Play/Pause button (larger, primary)
        _buildPrimaryControlButton(
          context: context,
          icon: state.isPlaying ? Icons.pause : Icons.play_arrow,
          onPressed: () => useCase.playPause(),
        ),
        
        // Stop button
        _buildControlButton(
          icon: Icons.stop,
          onPressed: state.currentTrack != null ? () => useCase.stop() : null,
          size: 48,
        ),
        
        // Next button
        _buildControlButton(
          icon: Icons.skip_next,
          onPressed: state.hasNextTrack ? () => useCase.next() : null,
          size: 48,
        ),
      ],
    );
  }

  /// Builds control buttons for loading state
  Widget _buildControlButtonsLoading() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildControlButton(icon: Icons.skip_previous, onPressed: null, size: 48),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.grey.shade300,
          ),
          child: const Center(
            child: SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ),
        ),
        _buildControlButton(icon: Icons.stop, onPressed: null, size: 48),
        _buildControlButton(icon: Icons.skip_next, onPressed: null, size: 48),
      ],
    );
  }

  /// Builds control buttons for error state
  Widget _buildControlButtonsError(
    BuildContext context,
    MediaControlUseCase useCase,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildControlButton(icon: Icons.skip_previous, onPressed: null, size: 48),
        _buildPrimaryControlButton(
          context: context,
          icon: Icons.play_arrow,
          onPressed: () => useCase.playPause(),
        ),
        _buildControlButton(icon: Icons.stop, onPressed: null, size: 48),
        _buildControlButton(icon: Icons.skip_next, onPressed: null, size: 48),
      ],
    );
  }

  /// Builds a standard control button
  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required double size,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon),
      iconSize: size,
      color: onPressed != null ? Colors.grey.shade700 : Colors.grey.shade400,
    );
  }

  /// Builds the primary play/pause control button for desktop
  Widget _buildPrimaryControlButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: Colors.white,
        ),
        iconSize: 40,
      ),
    );
  }

  /// Builds volume control with percentage display - Requirement 5.4
  Widget _buildVolumeControl(MediaState state, MediaControlUseCase useCase) {
    return Consumer(
      builder: (context, ref, child) => _buildVolumeControlContent(context, state, useCase),
    );
  }

  Widget _buildVolumeControlContent(BuildContext context, MediaState state, MediaControlUseCase useCase) {
    final volumePercentage = (state.volume * 100).round();
    
    return Container(
      constraints: const BoxConstraints(maxWidth: 500),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Volume header with percentage
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Volume',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$volumePercentage%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.deepPurple.shade700,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Volume control row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Volume down button
              IconButton(
                onPressed: state.volume > 0 ? () => useCase.volumeDown() : null,
                icon: Icon(
                  _getVolumeIcon(state.volume),
                  color: state.volume > 0 
                      ? Colors.grey.shade700 
                      : Colors.grey.shade400,
                ),
                iconSize: 28,
              ),
              
              // Volume slider
              SizedBox(
                width: 300,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 8,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 12,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 20,
                    ),
                    activeTrackColor: Colors.deepPurple,
                    inactiveTrackColor: Colors.grey.shade300,
                    thumbColor: Colors.deepPurple,
                    overlayColor: Colors.deepPurple.withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value: state.volume,
                    onChanged: (value) => useCase.setVolume(value),
                    min: 0,
                    max: 1,
                  ),
                ),
              ),
              
              // Volume up button
              IconButton(
                onPressed: state.volume < 1 ? () => useCase.volumeUp() : null,
                icon: Icon(
                  Icons.volume_up,
                  color: state.volume < 1 
                      ? Colors.grey.shade700 
                      : Colors.grey.shade400,
                ),
                iconSize: 28,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Gets appropriate volume icon based on volume level
  IconData _getVolumeIcon(double volume) {
    if (volume == 0) {
      return Icons.volume_off;
    } else if (volume < 0.5) {
      return Icons.volume_down;
    } else {
      return Icons.volume_up;
    }
  }



  /// Builds enhanced track selection with better UI for desktop
  Widget _buildTrackSelection(WidgetRef ref) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 800),
      child: FutureBuilder<List<MediaTrack>>(
        future: ref.read(mediaRepositoryProvider).getAvailableTracks(),
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data!.isNotEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sample Tracks',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 16),
                ...snapshot.data!.asMap().entries.map((entry) {
                  final index = entry.key;
                  final track = entry.value;
                  return Consumer(
                    builder: (context, ref, child) {
                      final mediaStateAsync = ref.watch(mediaStateProvider);
                      final isCurrentTrack = mediaStateAsync.maybeWhen(
                        data: (state) => state.currentTrack?.id == track.id,
                        orElse: () => false,
                      );
                      
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        elevation: isCurrentTrack ? 6 : 2,
                        color: isCurrentTrack 
                            ? Colors.deepPurple.shade50 
                            : null,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: isCurrentTrack 
                                  ? Colors.deepPurple.shade100
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: isCurrentTrack
                                  ? Icon(
                                      Icons.music_note,
                                      color: Colors.deepPurple.shade700,
                                      size: 24,
                                    )
                                  : Text(
                                      '${index + 1}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                            ),
                          ),
                          title: Text(
                            track.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: isCurrentTrack 
                                  ? FontWeight.w600 
                                  : FontWeight.normal,
                              color: isCurrentTrack 
                                  ? Colors.deepPurple.shade700
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            '${track.artist}${track.album != null ? ' • ${track.album}' : ''}',
                            style: TextStyle(
                              color: isCurrentTrack 
                                  ? Colors.deepPurple.shade600
                                  : Colors.grey.shade600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatDuration(track.duration ?? Duration.zero),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.play_circle_outline,
                                color: isCurrentTrack 
                                    ? Colors.deepPurple.shade600
                                    : Colors.grey.shade400,
                              ),
                            ],
                          ),
                          onTap: () => ref
                              .read(mediaControlUseCaseProvider)
                              .playTrack(track),
                        ),
                      );
                    },
                  );
                }),
              ],
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading tracks',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.red.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          } else {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
        },
      ),
    );
  }

  /// Formats duration for display
  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}