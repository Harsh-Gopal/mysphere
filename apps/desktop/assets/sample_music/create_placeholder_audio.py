#!/usr/bin/env python3
"""
Create placeholder audio files for testing.
This creates minimal MP3 files with silence.
"""

import struct
import os

def create_minimal_mp3(filename, duration_seconds):
    """Create a minimal MP3 file with silence."""
    # This is a very basic MP3 header for a silent file
    # In a real implementation, you'd use a proper audio library
    
    # MP3 frame header for 44.1kHz, stereo, 128kbps
    mp3_header = b'\xFF\xFB\x90\x00'
    
    # Calculate approximate number of frames needed
    frames_per_second = 38.28  # Approximate for 128kbps MP3
    total_frames = int(duration_seconds * frames_per_second)
    
    # Create a minimal MP3 file
    with open(filename, 'wb') as f:
        # Write ID3v2 header (minimal)
        f.write(b'ID3\x03\x00\x00\x00\x00\x00\x00')
        
        # Write MP3 frames (simplified)
        for _ in range(max(1, total_frames)):
            f.write(mp3_header)
            # Add some padding to make it a valid frame
            f.write(b'\x00' * 144)  # Approximate frame size for 128kbps

def main():
    # Create the three sample tracks
    tracks = [
        ('track1.mp3', 225),  # 3:45
        ('track2.mp3', 252),  # 4:12
        ('track3.mp3', 178),  # 2:58
    ]
    
    print("Creating placeholder audio files...")
    
    for filename, duration in tracks:
        create_minimal_mp3(filename, duration)
        file_size = os.path.getsize(filename)
        print(f"Created {filename} ({duration//60}:{duration%60:02d}) - {file_size} bytes")
    
    print("Placeholder audio files created successfully!")

if __name__ == '__main__':
    main()