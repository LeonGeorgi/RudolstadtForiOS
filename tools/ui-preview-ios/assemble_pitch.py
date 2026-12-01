#!/usr/bin/env python3
"""Assemble a portrait pitch draft from native preview stills."""

import argparse
import json
import math
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile


WIDTH, HEIGHT, FPS = 1080, 1920, 30


def parse_shot(value):
    name, separator, duration = value.partition('=')
    if not separator or not re.fullmatch(r'[A-Za-z0-9_-]+', name):
        raise argparse.ArgumentTypeError('expected NAME=SECONDS')
    try:
        frame_count = float(duration) * FPS
    except ValueError as error:
        raise argparse.ArgumentTypeError('duration must be numeric') from error
    if not math.isfinite(frame_count) or not 1 <= round(frame_count) <= 2**31 - 1:
        raise argparse.ArgumentTypeError('duration is outside the encoder’s frame range')
    return name, round(frame_count)


def locate_shots(preview, shots):
    manifest = json.loads((preview / 'manifest.json').read_text())
    if (not isinstance(manifest, dict) or manifest.get('isIOSAppOnMac') is not True
            or manifest.get('compiledForMacCatalyst') is not False):
        raise ValueError('expected a native iOS preview manifest')
    images = {image['name']: image['file'] for image in manifest['images']}
    frames = []
    for name, frame_count in shots:
        filename = images.get(name)
        if filename is None:
            raise ValueError(f'unknown preview scene: {name}')
        if filename != f'{name}.png':
            raise ValueError(f'invalid PNG name in the manifest for scene: {name}')
        path = (preview / filename).resolve(strict=True)
        if path.parent != preview or not path.is_file():
            raise ValueError(f'expected a regular PNG in the preview directory: {filename}')
        frames.append((path, frame_count))
    return frames


def encode_video(ffmpeg, frames, output):
    command = [ffmpeg, '-hide_banner', '-loglevel', 'error', '-nostdin']
    filters = []
    for index, (png, frame_count) in enumerate(frames):
        command.extend(['-f', 'image2', '-pattern_type', 'none', '-i', str(png)])
        filters.append(
            f'[{index}:v]scale={WIDTH}:{HEIGHT}:force_original_aspect_ratio=decrease:'
            f'force_divisible_by=2:flags=lanczos,'
            f'pad={WIDTH}:{HEIGHT}:(ow-iw)/2:(oh-ih)/2:color=0x131315,setsar=1,format=yuv420p,'
            f'loop=loop={frame_count - 1}:size=1:start=0,settb=1/{FPS},setpts=N[s{index}]'
        )
    if len(frames) > 1:
        labels = ''.join(f'[s{index}]' for index in range(len(frames)))
        filters.append(f'{labels}concat=n={len(frames)}:v=1:a=0[video]')
    command.extend([
        '-filter_complex_threads', '1', '-filter_complex', ';'.join(filters),
        '-map', '[video]' if len(frames) > 1 else '[s0]',
        '-r', str(FPS), '-an', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '18',
        '-movflags', '+faststart', str(output),
    ])
    subprocess.run(command, check=True)


def verify_video(ffprobe, path, expected_frames):
    result = subprocess.run([
        ffprobe, '-v', 'error', '-select_streams', 'v:0', '-show_entries',
        'stream=codec_name,width,height,avg_frame_rate,nb_frames', '-of', 'json', str(path),
    ], check=True, text=True, capture_output=True)
    streams = json.loads(result.stdout)['streams']
    expected = {
        'codec_name': 'h264', 'width': WIDTH, 'height': HEIGHT,
        'avg_frame_rate': f'{FPS}/1', 'nb_frames': str(expected_frames),
    }
    if streams != [expected]:
        raise ValueError(f'video properties differ from the expected {WIDTH}×{HEIGHT}, {FPS} fps and '
                         f'{expected_frames} frames: {streams}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('preview', type=Path, help='directory containing the preview manifest and PNG files')
    parser.add_argument('--shot', type=parse_shot, action='append', required=True, metavar='NAME=SECONDS',
                        help='manifest scene name and duration, repeated in playback order')
    parser.add_argument('--output', type=Path, required=True, help='destination MP4 file')
    args = parser.parse_args()

    if args.output.suffix.lower() != '.mp4':
        parser.error('--output must end in .mp4')
    ffmpeg = shutil.which('ffmpeg')
    ffprobe = shutil.which('ffprobe')
    if not ffmpeg or not ffprobe:
        parser.error('ffmpeg and ffprobe must be on PATH')

    frames = locate_shots(args.preview.expanduser().resolve(), args.shot)
    total_frames = sum(frame_count for _, frame_count in frames)
    output = args.output.expanduser().absolute()
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.pitch-', dir=output.parent) as temporary:
        video = Path(temporary) / 'pitch.mp4'
        encode_video(ffmpeg, frames, video)
        verify_video(ffprobe, video, total_frames)
        video.replace(output)
    print(f'Wrote {len(frames)} scenes, {total_frames / FPS:.2f}s at {WIDTH}×{HEIGHT} to {output}')


if __name__ == '__main__':
    try:
        main()
    except (KeyError, OSError, TypeError, ValueError, subprocess.SubprocessError) as error:
        print(f'Could not assemble pitch: {error}', file=sys.stderr)
        sys.exit(1)
