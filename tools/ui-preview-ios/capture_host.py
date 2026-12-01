#!/usr/bin/env python3
"""Capture the signed iOS preview host through LaunchServices, without Simulator."""
import base64
import json
from pathlib import Path
import re
import subprocess
import tempfile
import time


def capture(app, output, selection='all', scale=2, view='compare', *, expected_idiom=None):
    selections = [selection] if isinstance(selection, str) else list(selection)
    if not selections or any(not isinstance(value, str) or not value or value.startswith('--')
                             for value in selections):
        raise ValueError('Provide at least one preview page or prefix')
    selection_args = [argument for value in selections for argument in ('--only', value)]
    started = time.perf_counter()
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='ios-component-capture-') as temporary:
        temporary = Path(temporary)
        stdout, stderr = temporary / 'stdout', temporary / 'stderr'
        result = subprocess.run([
            '/usr/bin/open', '-W', '-n', '--stdout', str(stdout), '--stderr', str(stderr),
            str(app), '--args', '--capture', *selection_args, '--scale', str(scale), '--view', view,
        ], text=True, capture_output=True, timeout=240)
        manifest = None
        captured = []
        diagnostics = []
        if not stdout.is_file():
            raise RuntimeError('No capture output: ' + result.stderr[-2000:])
        with stdout.open() as stream:
            for line in stream:
                if line.startswith('PREVIEW_IMAGE: '):
                    image = json.loads(line.removeprefix('PREVIEW_IMAGE: '))
                    if not re.fullmatch(r'[a-zA-Z0-9_-]+\.png', image['file']):
                        raise RuntimeError('Invalid preview filename')
                    filename = image['file']
                    (temporary / filename).write_bytes(base64.b64decode(image['pngBase64'], validate=True))
                    captured.append(filename)
                elif line.startswith('PREVIEW_OUTPUT: '):
                    manifest = json.loads(line.removeprefix('PREVIEW_OUTPUT: '))
                elif line.startswith('PREVIEW_ERROR: '):
                    diagnostics.append(line.strip())
        if result.returncode or manifest is None:
            errors = stderr.read_text() if stderr.is_file() else ''
            detail = ' '.join(diagnostics) or errors[-2000:] or result.stderr[-2000:]
            raise RuntimeError('No capture result: ' + detail)
        if manifest.get('selections', [manifest.get('selection')]) != selections:
            raise RuntimeError('Preview host did not render the requested selections')
        if not manifest['isIOSAppOnMac'] or manifest['compiledForMacCatalyst']:
            raise RuntimeError('Expected a real iOS app on Mac, not a Catalyst build')
        if expected_idiom is not None and manifest['userInterfaceIdiom'] != expected_idiom:
            raise RuntimeError(f'Unexpected UIKit idiom: {manifest["userInterfaceIdiom"]}')
        if captured != [image['file'] for image in manifest['images']]:
            raise RuntimeError('Incomplete preview export')
        for filename in captured:
            (temporary / filename).replace(output / filename)
    manifest['launchToPNGsSeconds'] = time.perf_counter() - started
    return manifest
