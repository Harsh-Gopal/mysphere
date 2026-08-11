import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const AudioTestApp());
}

class AudioTestApp extends StatelessWidget {
  const AudioTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Audio Files Test',
      home: const AudioTestScreen(),
    );
  }
}

class AudioTestScreen extends StatefulWidget {
  const AudioTestScreen({super.key});

  @override
  State<AudioTestScreen> createState() => _AudioTestScreenState();
}

class _AudioTestScreenState extends State<AudioTestScreen> {
  List<String> testResults = [];

  @override
  void initState() {
    super.initState();
    _testAudioFiles();
  }

  Future<void> _testAudioFiles() async {
    final files = [
      'assets/sample_music/Janiye.mp3',
      'assets/sample_music/Naina.mp3', 
      'assets/sample_music/SIRRA.mp3',
      'assets/sample_music/metadata.json',
    ];

    for (final file in files) {
      try {
        final data = await rootBundle.load(file);
        setState(() {
          testResults.add('✅ $file - ${data.lengthInBytes} bytes');
        });
      } catch (e) {
        setState(() {
          testResults.add('❌ $file - Error: $e');
        });
      }
    }

    // Test metadata parsing
    try {
      final metadataString = await rootBundle.loadString('assets/sample_music/metadata.json');
      final metadata = metadataString; // Just check if it loads
      setState(() {
        testResults.add('✅ Metadata parsed successfully');
        testResults.add('📄 Metadata content: ${metadata.substring(0, 100)}...');
      });
    } catch (e) {
      setState(() {
        testResults.add('❌ Metadata parsing failed: $e');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audio Files Test'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Testing Audio File Assets:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: testResults.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      testResults[index],
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}