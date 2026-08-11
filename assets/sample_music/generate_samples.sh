#!/bin/bash
# Generate sample audio files for testing
# This creates silent audio files of different durations

# Check if ffmpeg is available
if ! command -v ffmpeg &> /dev/null; then
    echo "ffmpeg not found. Please install ffmpeg to generate sample audio files."
    echo "On macOS: brew install ffmpeg"
    exit 1
fi

# Generate silent audio files
echo "Generating sample audio files..."

# Track 1 - 3:45 (225 seconds)
ffmpeg -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=44100 -t 225 -c:a mp3 -b:a 128k track1.mp3 -y

# Track 2 - 4:12 (252 seconds)  
ffmpeg -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=44100 -t 252 -c:a mp3 -b:a 128k track2.mp3 -y

# Track 3 - 2:58 (178 seconds)
ffmpeg -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=44100 -t 178 -c:a mp3 -b:a 128k track3.mp3 -y

echo "Sample audio files generated successfully!"
echo "Files created:"
echo "  - track1.mp3 (3:45)"
echo "  - track2.mp3 (4:12)" 
echo "  - track3.mp3 (2:58)"