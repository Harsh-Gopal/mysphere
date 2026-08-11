import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:core/core.dart';
import 'package:media_control/media_control.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        mediaRepositoryProvider.overrideWith((ref) => ref.watch(platformMediaRepositoryProvider)),
      ],
      child: const TestApp(),
    ),
  );
}

class TestApp extends StatelessWidget {
  const TestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Media Playback Test',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const MediaTestScreen(),
    );
  }
}

class MediaTestScreen extends ConsumerWidget {
  const MediaTestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mediaStateAsync = ref.watch(mediaStateProvider);
    final mediaUseCase = ref.watch(mediaControlUseCaseProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Media Playback Test'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Status indicator
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: mediaStateAsync.when(
                data: (state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status: ${state.playbackState.name}'),
                    Text('Volume: ${(state.volume * 100).round()}%'),
                    if (state.currentTrack != null) ...[
                      Text('Track: ${state.currentTrack!.title}'),
                      Text('Artist: ${state.currentTrack!.artist}'),
                      Text('Position: ${_formatDuration(state.position)} / ${_formatDuration(state.duration)}'),
                    ] else
                      const Text('No track loaded'),
                  ],
                ),
                loading: () => const Text('Loading...'),
                error: (error, stack) => Text('Error: $error'),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Test buttons
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () => mediaUseCase.play(),
                  child: const Text('Play'),
                ),
                ElevatedButton(
                  onPressed: () => mediaUseCase.pause(),
                  child: const Text('Pause'),
                ),
                ElevatedButton(
                  onPressed: () => mediaUseCase.stop(),
                  child: const Text('Stop'),
                ),
                ElevatedButton(
                  onPressed: () => mediaUseCase.next(),
                  child: const Text('Next'),
                ),
                ElevatedButton(
                  onPressed: () => mediaUseCase.previous(),
                  child: const Text('Previous'),
                ),
                ElevatedButton(
                  onPressed: () => mediaUseCase.setVolume(0.8),
                  child: const Text('Volume 80%'),
                ),
                ElevatedButton(
                  onPressed: () => mediaUseCase.setVolume(0.3),
                  child: const Text('Volume 30%'),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Available tracks
            Expanded(
              child: FutureBuilder<List<MediaTrack>>(
                future: ref.read(mediaRepositoryProvider).getAvailableTracks(),
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Available Tracks:',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView.builder(
                            itemCount: snapshot.data!.length,
                            itemBuilder: (context, index) {
                              final track = snapshot.data![index];
                              return ListTile(
                                title: Text(track.title),
                                subtitle: Text('${track.artist} - ${track.album}'),
                                trailing: Text(_formatDuration(track.duration ?? Duration.zero)),
                                onTap: () => mediaUseCase.playTrack(track),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  } else if (snapshot.hasError) {
                    return Text('Error loading tracks: ${snapshot.error}');
                  } else {
                    return const CircularProgressIndicator();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}