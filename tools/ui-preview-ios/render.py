#!/usr/bin/env python3
"""Build and view the shared component library as an iOS app on Apple silicon."""
import argparse
import fcntl
import json
import math
import os
from pathlib import Path
import platform
import plistlib
import pwd
import signal
import shutil
import subprocess
import sys
import time

from capture_host import capture

TOOL = Path(__file__).resolve().parent
ROOT = TOOL.parent.parent
sys.path.insert(0, str(TOOL.parent / 'ui-preview'))
from render import IMAGE_SETS, FONTS, COLOR_SETS, ASSETS, COLORS, digest, write_index

PROJECT = TOOL / 'ComponentPreviewHost/ComponentPreviewHost.xcodeproj'
SOURCES = TOOL / 'ComponentPreviewHost/ComponentPreviewHost'
BUILD = ROOT / 'artifacts/ui-preview-ios/build'
HOST_NAME = 'ComponentPreviewHost'
PHONE_HOST_NAME = 'ComponentPreviewHostPhone'


def run(command, log=None):
    if log is None:
        return subprocess.run([str(item) for item in command], check=True, text=True, capture_output=True).stdout
    with log.open('w') as stream:
        result = subprocess.run([str(item) for item in command], stdout=stream, stderr=subprocess.STDOUT)
    if result.returncode:
        raise RuntimeError(f'Command failed ({result.returncode}). See {log}')


def link(source, destination):
    destination.parent.mkdir(parents=True, exist_ok=True)
    target = os.path.relpath(source, destination.parent)
    if destination.is_symlink() and os.readlink(destination) == target:
        return
    if destination.exists() or destination.is_symlink():
        if not destination.is_symlink():
            raise RuntimeError(f'Refusing to replace a non-generated source: {destination}')
        destination.unlink()
    destination.symlink_to(target)


def prepare():
    settings = PROJECT / 'project.xcworkspace/xcuserdata' / (pwd.getpwuid(os.getuid()).pw_name + '.xcuserdatad') / 'WorkspaceSettings.xcsettings'
    if not settings.exists():
        settings.parent.mkdir(parents=True, exist_ok=True)
        settings.write_bytes(plistlib.dumps({
            'BuildLocationStyle': 'UseAppPreferences',
            'DerivedDataLocationStyle': 'AbsolutePath',
            'DerivedDataCustomLocation': str(BUILD / 'XcodeDerivedData'),
        }))
    # Xcode's synchronized group compiles these original files, not copied views.
    linked = SOURCES / 'LinkedSources'
    wanted = set()
    for directory, files in [
        (ROOT / 'iosApp/Shared/Components', sorted((ROOT / 'iosApp/Shared/Components').rglob('*.swift'))),
        (TOOL.parent / 'ui-preview', sorted((TOOL.parent / 'ui-preview').glob('*.swift'))),
    ]:
        for source in files:
            if source.name == 'RenderComponents.swift':
                continue
            destination = linked / directory.name / source.relative_to(directory)
            link(source, destination)
            wanted.add(destination)
    for old in linked.rglob('*.swift'):
        if old not in wanted and old.is_symlink():
            old.unlink()
    resources = SOURCES / 'Resources'
    resource_inputs = []
    for name in FONTS:
        source = ROOT / 'iosApp/Shared/Resources' / name
        link(source, resources / name)
        resource_inputs.append(source)
    for locale in ['en', 'de']:
        source = ROOT / 'iosApp/Shared' / f'{locale}.lproj/Localizable.strings'
        link(source, resources / f'{locale}.lproj/Localizable.strings')
        resource_inputs.append(source)
    sets = [ASSETS / name for name in IMAGE_SETS] + [COLORS / name for name in COLOR_SETS]
    files = sorted(file for source in sets for file in source.rglob('*') if file.is_file())
    fingerprint = digest(files, 'iphoneos-18-original-assets-v1')
    stamp = BUILD / 'assets.sha256'
    compiled = BUILD / 'Resources'
    compiled.mkdir(exist_ok=True)
    if not (compiled / 'Assets.car').exists() or not stamp.exists() or stamp.read_text() != fingerprint:
        catalog = BUILD / 'Assets.xcassets'
        if catalog.exists():
            shutil.rmtree(catalog)
        catalog.mkdir()
        (catalog / 'Contents.json').write_text('{"info":{"author":"xcode","version":1}}\n')
        for source in sets:
            shutil.copytree(source, catalog / source.name)
        # Precompile original catalogs to avoid generated Color symbols colliding
        # with the app's existing shared Color extensions.
        run(['xcrun', 'actool', catalog, '--compile', compiled, '--platform', 'iphoneos',
             '--minimum-deployment-target', '18.0', '--target-device', 'iphone', '--target-device', 'ipad',
             '--output-partial-info-plist', BUILD / 'asset-info.plist'], BUILD / 'assets.log')
        stamp.write_text(fingerprint)
    link(compiled / 'Assets.car', resources / 'Assets.car')
    host_sources = (file for file in SOURCES.rglob('*.swift') if not file.is_symlink())
    project_inputs = PROJECT.glob('project.*proj')
    return sorted([*wanted, *host_sources, *resource_inputs, compiled / 'Assets.car',
                   *project_inputs, Path(__file__)])


def stop_host(app):
    executable_name = app.stem
    running = subprocess.run(['pgrep', '-u', str(os.getuid()), '-x', executable_name], capture_output=True, text=True)
    if running.returncode not in (0, 1):
        raise RuntimeError('Cannot check preview process: ' + running.stderr.strip())
    if not running.stdout:
        return
    wrapper = (app / 'Wrapper').resolve()
    expected = wrapper / app.name / executable_name
    # LaunchServices runs the executable from a read-only mount of its Wrapper directory.
    mount_prefix = f'{wrapper} on '
    mounts = [
        Path(line.removeprefix(mount_prefix).partition(' (')[0])
        for line in run(['/sbin/mount', '-t', 'nullfs']).splitlines()
        if line.startswith(mount_prefix)
    ]
    for value in running.stdout.split():
        pid = int(value)
        process = subprocess.run(['ps', '-ww', '-p', str(pid), '-o', 'comm='],
                                 capture_output=True, text=True)
        if process.returncode:
            continue
        executable = Path(process.stdout.strip()).resolve()
        is_mounted_host = executable.parts[-2:] == expected.parts[-2:] and any(
            executable.is_relative_to(mount) for mount in mounts
        )
        if executable != expected and not is_mounted_host:
            continue
        os.kill(pid, signal.SIGTERM)
        for _ in range(50):
            try:
                os.kill(pid, 0)
            except ProcessLookupError:
                break
            time.sleep(0.1)
        else:
            raise RuntimeError('Preview host did not exit; its app bundle was not replaced')


def package(app, product):
    # The wrapper must never be replaced while the iOS app is running/mounted.
    stop_host(app)
    if app.exists():
        shutil.rmtree(app)
    (app / 'Wrapper').mkdir(parents=True)
    run(['ditto', product, app / 'Wrapper' / product.name])
    (app / 'WrappedBundle').symlink_to('Wrapper/' + product.name)


def build_fingerprint(inputs, settings):
    developer = Path(run(['xcode-select', '-p']).strip())
    sdk = Path(run(['xcrun', '--sdk', 'iphoneos', '--show-sdk-path']).strip())
    metadata = [developer.parent / 'version.plist', sdk / 'SDKSettings.plist']
    return digest(inputs + [file for file in metadata if file.is_file()],
                  json.dumps([str(developer), str(sdk), settings]))


def ensure_host(app, product, derived_data, build, inputs, settings, *, rebuild):
    stamp = build / 'host.sha256'
    fingerprint = build_fingerprint(inputs, settings)
    executable = app / 'WrappedBundle' / app.stem
    if not rebuild and executable.is_file() and stamp.is_file() and stamp.read_text() == fingerprint:
        stop_host(app)
        return True

    stamp.unlink(missing_ok=True)
    run(['xcodebuild', '-project', PROJECT, '-scheme', HOST_NAME,
         '-configuration', 'Debug', '-destination', 'platform=macOS,arch=arm64',
         '-derivedDataPath', derived_data, *settings, 'build'], build / 'build.log')
    if build_fingerprint(inputs, settings) != fingerprint:
        raise RuntimeError('Preview inputs changed during the build. Run the export again.')
    package(app, product)
    stamp.write_text(fingerprint)
    return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--only', action='append',
                        help='Page name or prefix. Repeat to export several groups in one launch.')
    parser.add_argument('--output', type=Path)
    parser.add_argument('--device', choices=['ipad', 'iphone'], default='ipad',
                        help='Use the iPad library or the iPhone single-screen host')
    parser.add_argument('--scale', type=float, default=2)
    parser.add_argument('--live', action='store_true', help='Open the interactive gallery instead of exporting PNGs')
    parser.add_argument('--view', choices=['single', 'compare'], default='compare', help='Interactive library layout')
    parser.add_argument('--prepare', action='store_true', help='Only prepare shared sources and resources for Xcode')
    parser.add_argument('--rebuild', action='store_true', help='Invoke the incremental build even when inputs match')
    args = parser.parse_args()
    if sys.platform != 'darwin' or platform.machine() != 'arm64':
        parser.error('Requires an Apple silicon Mac with Xcode and local development signing')
    if not math.isfinite(args.scale) or not 0 < args.scale <= 4:
        parser.error('--scale must be greater than zero and at most four')
    phone = args.device == 'iphone'
    name = PHONE_HOST_NAME if phone else HOST_NAME
    build = BUILD / 'iPhone' if phone else BUILD
    if not args.live:
        name = 'ComponentPreviewCapturePhone' if phone else 'ComponentPreviewCapture'
        build = build / 'Capture'
    derived_data = build / 'DerivedData'
    app = build / (name + '.app')
    product = derived_data / 'Build/Products/Debug-iphoneos' / app.name
    output = (args.output or ROOT / 'artifacts/ui-preview-ios' / ('gallery-iphone' if phone else 'gallery'))
    selections = args.only or ['all']
    if phone and selections == ['all']:
        selections = ['artist-overview-list-light']
    if args.live and len(selections) != 1:
        parser.error('--live accepts one initial selection')
    if phone and any(selection == 'host' or selection.startswith('host-') for selection in selections):
        parser.error('The iPhone host opens a single gallery example. Select a page with --only.')
    build.mkdir(parents=True, exist_ok=True)
    with (BUILD / 'render.lock').open('w') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        started = time.perf_counter()
        inputs = prepare()
        if args.prepare:
            print(PROJECT)
            return
        build_started = time.perf_counter()
        settings = [
            f'TARGETED_DEVICE_FAMILY={1 if phone else 2}', f'PRODUCT_NAME={name}',
            f'PRODUCT_BUNDLE_IDENTIFIER=de.leongeorgi.preview.{name}',
        ]
        reused_build = ensure_host(app, product, derived_data, build, inputs, settings, rebuild=args.rebuild)
        build_seconds = 0 if reused_build else time.perf_counter() - build_started
        if phone and plistlib.loads((app / 'WrappedBundle' / 'Info.plist').read_bytes()).get('UIDeviceFamily') != [1]:
            raise RuntimeError('Expected an iPhone-only build (UIDeviceFamily = [1])')
        if args.live:
            launch_options = ['--phone-preview'] if phone else []
            run(['/usr/bin/open', '-n', app, '--args', '--only', selections[0], '--view', args.view, *launch_options])
            print(f'Opened {args.device} preview host in {time.perf_counter() - started:.2f}s')
            return
        output = output.expanduser().resolve()
        result = capture(app, output, selections, args.scale, args.view, expected_idiom=0 if phone else 1)
        result.update(reusedBuild=reused_build, buildSeconds=build_seconds, totalSeconds=time.perf_counter() - started)
        write_index(output, result, platform_name=f'iOS on Mac (Designed for {"iPhone" if phone else "iPad"})')
        (output / 'manifest.json').write_text(json.dumps(result, indent=2, ensure_ascii=False) + '\n')
        print(f"Rendered {len(result['images'])} iOS pages in {result['totalSeconds']:.2f}s "
              f"(build {build_seconds:.2f}s, launch/export {result['launchToPNGsSeconds']:.2f}s)")
        print(output / 'index.html')


if __name__ == '__main__':
    try:
        main()
    except (RuntimeError, OSError, ValueError, subprocess.SubprocessError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
