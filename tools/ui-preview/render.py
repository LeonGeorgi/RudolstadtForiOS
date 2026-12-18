#!/usr/bin/env python3
"""Render real shared SwiftUI components on macOS, without Simulator or app data."""
import argparse
import fcntl
import hashlib
import html
import json
import math
import os
import platform
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import time

TOOL = Path(__file__).resolve().parent
ROOT = TOOL.parent.parent
SHARED = ROOT / 'iosApp/Shared'
FEATURE_SOURCES = (
    'Artist/Detail/Layout/*.swift',
    'Artist/Overview/ArtistCollection.swift',
    'Artist/Overview/ArtistGridContent.swift',
    'Artist/Overview/ArtistOverview*.swift',
    'Friends/Recommendations/*.swift',
    'Location/LocationList.swift',
    'News/NewsList.swift',
    'News/NewsArticle.swift',
    'News/NewsRowContent.swift',
    'Schedule/Timeline/*.swift',
    'Schedule/PersonalPlan/*.swift',
    'Schedule/ScheduleEventRowContent.swift',
    'Schedule/ScheduleListContent.swift',
    'Schedule/ScheduleNavigation.swift',
    'Stage/StageDetailHeaders.swift',
    'Stage/StageDetailLayout.swift',
    'Stage/StageDetailMap.swift',
    'Stage/StageDetailSections.swift',
)
ASSETS = ROOT / 'iosApp/Shared/Assets.xcassets'
COLORS = ROOT / 'iosApp/Shared/Colors.xcassets'
BUILD = Path('/tmp') / f'RudolstadtUIComponents-{os.getuid()}'
APP = BUILD / 'ComponentGallery.app'
BINARY = APP / 'Contents/MacOS/RenderComponents'
RESOURCES = APP / 'Contents/Resources'
IMAGE_SETS = [f'rating-heart-{number}.imageset' for number in (1, 2, 3)] + [
    'placeholder.imageset', 'placeholder_thumb.imageset', 'artist-note-paper-texture.imageset',
    'facebook.imageset', 'instagram.imageset', 'spotify.imageset',
]
FONTS = ['PatrickHand-Regular.ttf']
COLOR_SETS = sorted(path.name for path in COLORS.glob('*.colorset'))


def app_sources():
    sources = sorted((SHARED / 'Components').rglob('*.swift'))
    for pattern in FEATURE_SOURCES:
        matches = sorted((SHARED / 'Screens').glob(pattern))
        if not matches:
            raise FileNotFoundError(f'Missing gallery source: {pattern}')
        sources.extend(matches)
    return sources


def run(arguments, *, log_path=None):
    result = subprocess.run([str(value) for value in arguments], text=True, capture_output=True)
    if log_path is not None:
        log_path.write_text(result.stdout + result.stderr)
    if result.returncode:
        raise RuntimeError(f'Command failed ({result.returncode}): {arguments[0]}\n'
                           f'{result.stdout}\n{result.stderr}')
    return result.stdout


def digest(files, extra=''):
    checksum = hashlib.sha256(extra.encode())
    for path in files:
        checksum.update(str(path).encode())
        checksum.update(path.read_bytes())
    return checksum.hexdigest()


def changed(stamp, value):
    return not stamp.exists() or stamp.read_text() != value


def prepare_assets():
    sets = [ASSETS / name for name in IMAGE_SETS] + [COLORS / name for name in COLOR_SETS]
    files = sorted(path for source in sets for path in source.rglob('*') if path.is_file())
    fingerprint = digest(files, 'mac-3x-fallback-v1')
    stamp = BUILD / 'assets.sha256'
    if (RESOURCES / 'Assets.car').exists() and not changed(stamp, fingerprint):
        return
    catalog = BUILD / 'Assets.xcassets'
    catalog.mkdir(exist_ok=True)
    (catalog / 'Contents.json').write_text('{"info":{"author":"xcode","version":1}}\n')
    for name in IMAGE_SETS:
        destination = catalog / name
        if destination.exists():
            shutil.rmtree(destination)
        shutil.copytree(ASSETS / name, destination)
        # macOS catalogs select 1x/2x representations. Reuse an unchanged 3x
        # source image for resizable artwork when the app has no 2x entry.
        metadata_path = destination / 'Contents.json'
        metadata = json.loads(metadata_path.read_text())
        images = metadata.get('images', [])
        if not any(image.get('filename') and image.get('scale') in ('1x', '2x') for image in images):
            fallback = next((image for image in images if image.get('filename') and image.get('scale') == '3x'), None)
            if fallback is not None:
                metadata['images'] = [dict(fallback, scale='2x')]
                metadata_path.write_text(json.dumps(metadata, indent=2))
    for name in COLOR_SETS:
        destination = catalog / name
        if destination.exists():
            shutil.rmtree(destination)
        shutil.copytree(COLORS / name, destination)
    run(['xcrun', 'actool', catalog, '--compile', RESOURCES, '--platform', 'macosx',
         '--minimum-deployment-target', '13.0', '--output-format', 'human-readable-text'])
    stamp.write_text(fingerprint)


def compile_components():
    sources = app_sources() + sorted(TOOL.glob('*.swift'))
    sdk = run(['xcrun', '--sdk', 'macosx', '--show-sdk-path']).strip()
    version = run(['xcrun', 'swiftc', '--version'])
    target = f'{platform.machine()}-apple-macosx13.0'
    fingerprint = digest([*sources, Path(__file__)], sdk + version + target)
    stamp = BUILD / 'sources.sha256'
    if BINARY.exists() and not changed(stamp, fingerprint):
        return False
    objects = BUILD / 'Objects'
    objects.mkdir(exist_ok=True)
    outputs = {'': {'swift-dependencies': str(objects / 'master.swiftdeps')}}
    for source in sources:
        name = source.stem + '-' + hashlib.sha256(str(source).encode()).hexdigest()[:12]
        outputs[str(source)] = {kind: str(objects / (name + suffix)) for kind, suffix in
                                [('object', '.o'), ('dependencies', '.d'), ('swift-dependencies', '.swiftdeps')]}
    output_map = BUILD / 'output-file-map.json'
    output_map.write_text(json.dumps(outputs, sort_keys=True))
    run(['xcrun', 'swiftc', '-parse-as-library', '-swift-version', '5', '-Onone',
         '-incremental', '-emit-dependencies', '-enable-batch-mode', '-j', '4',
         '-output-file-map', output_map, '-driver-show-incremental',
         '-module-name', 'ComponentGallery', '-module-cache-path', BUILD / 'ModuleCache',
         '-sdk', sdk, '-target', target, *sources, '-o', BINARY], log_path=BUILD / 'compile.log')
    stamp.write_text(fingerprint)
    return True


def write_index(output, result, platform_name='macOS'):
    # Group light/dark examples together and make a large gallery quick to navigate.
    categories = {'schedule': 'Schedule', 'ratings': 'Ratings', 'badges': 'Time and locations',
                  'profiles': 'Friends and profiles', 'lists': 'Lists', 'artists': 'Artist grid',
                  'images': 'Images and loading states', 'details': 'Detail elements', 'news': 'News',
                  'states': 'Empty states', 'sections': 'Sections and status', 'controls': 'Controls',
                  'recommendations': 'Recommendation cards', 'plan': 'Personal plan', 'media': 'Media',
                  'friends': 'Friends recommendations', 'artist': 'Artist details', 'stage': 'Stage details',
                  'tabs': 'Day selector'}
    groups = {}
    revision = str(time.time_ns())
    for image in result['images']:
        category = image['name'].split('-', 1)[0]
        filename = html.escape(image['file'], quote=True)
        title = html.escape(image['title'])
        figure = (f'<figure><figcaption>{title}</figcaption>'
                  f'<a href="{filename}?v={revision}"><img loading="lazy" '
                  f'src="{filename}?v={revision}" alt="{title}"></a></figure>')
        groups.setdefault(category, []).append(figure)
    navigation = []
    sections = []
    for name, figures in groups.items():
        key = html.escape(name, quote=True)
        title = html.escape(categories.get(name, name))
        navigation.append(f'<a href="#{key}">{title}</a>')
        sections.append(f'<section id="{key}"><h2>{title}</h2><div class="grid">'
                        + ''.join(figures) + '</div></section>')
    page = ('<!doctype html><html lang="en"><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            '<title>Rudolstadt · Components</title><style>'
            'body{font:16px system-ui;margin:24px;background:#eee;color:#222}'
            'nav{display:flex;flex-wrap:wrap;gap:12px;margin:20px 0}section{margin-top:32px}'
            '.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,560px),1fr));gap:24px}'
            'figure{margin:0}figcaption{margin-bottom:8px}img{display:block;width:100%;height:auto}'
            'section{scroll-margin-top:20px}'
            '</style><h1>Components · Fixtures</h1>'
            f'<p>Native {html.escape(platform_name)} rendering. Verify the final appearance on iPhone.</p>'
            '<nav aria-label="Component areas">' + ''.join(navigation) + '</nav>'
            '<main>' + ''.join(sections) + '</main></html>')
    (output / 'index.html').write_text(page)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--only', default='all', help='Page prefix, e.g. schedule, ratings or schedule-standard')
    parser.add_argument('--output', type=Path, default=ROOT / 'artifacts/ui-preview')
    parser.add_argument('--scale', type=float, default=2, help='Pixels per point (default: 2)')
    args = parser.parse_args()
    if not math.isfinite(args.scale) or args.scale <= 0:
        parser.error('--scale must be a positive finite number')
    if sys.platform != 'darwin':
        parser.error('Requires macOS 13+ with the Xcode command-line toolchain')
    BUILD.mkdir(parents=True, exist_ok=True)
    # A user and an agent can invoke the tool concurrently without corrupting build caches.
    with (BUILD / 'render.lock').open('w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        started = time.perf_counter()
        BINARY.parent.mkdir(parents=True, exist_ok=True)
        RESOURCES.mkdir(parents=True, exist_ok=True)
        info = {'CFBundleExecutable': BINARY.name, 'CFBundleIdentifier': 'de.leongeorgi.Rudolstadt.ComponentGallery',
                'CFBundleName': 'ComponentGallery', 'CFBundlePackageType': 'APPL', 'NSHighResolutionCapable': True,
                'CFBundleDevelopmentRegion': 'en'}
        (APP / 'Contents/Info.plist').write_bytes(plistlib.dumps(info))
        prepare_assets()
        for name in FONTS:
            shutil.copy2(ROOT / 'iosApp/Shared/Resources' / name, RESOURCES / name)
        for locale in ['en', 'de']:
            directory = RESOURCES / f'{locale}.lproj'
            directory.mkdir(exist_ok=True)
            shutil.copy2(ROOT / 'iosApp/Shared' / f'{locale}.lproj/Localizable.strings', directory / 'Localizable.strings')
        build_started = time.perf_counter()
        compiled = compile_components()
        build_seconds = time.perf_counter() - build_started
        output = args.output.expanduser().resolve()
        output.mkdir(parents=True, exist_ok=True)
        stdout = run([BINARY, output, args.only, args.scale])
        result = json.loads(stdout.strip().splitlines()[-1])
        result.update(compiled=compiled, buildSeconds=build_seconds,
                      totalSeconds=time.perf_counter() - started, scale=args.scale)
        write_index(output, result)
        (output / 'manifest.json').write_text(json.dumps(result, indent=2, ensure_ascii=False) + '\n')
        print(f"{'Built and rendered' if compiled else 'Rendered'} {len(result['images'])} pages "
              f"in {result['totalSeconds']:.2f}s (render: {result['renderSeconds']:.2f}s)")
        print(output / 'index.html')


if __name__ == '__main__':
    try:
        main()
    except (RuntimeError, OSError, ValueError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
