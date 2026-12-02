import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/build_config.dart';
import '../config/endpoints.dart';
import '../config/packages.dart';
import '../errors.dart';
import '../host/process.dart';
import '../net/http.dart';
import 'installation.dart';
import 'macos_dmg.dart';

enum SelfUpdateResult { continueHere, installed, updated }

final class SelfUpdater {
  SelfUpdater(this.installation, {ReleaseChannel channel = BuildConfig.channel, Uri? source}) : source = source ?? _defaultSource(installation, channel);

  static const skipFlag = '--skip-self-update';
  static const _checkTimeout = Duration(seconds: 5);

  final Installation installation;

  /// Where the latest updater binary is downloaded from; null when none is
  /// published for this host, so the running binary is only relocated.
  final Uri? source;

  static Uri? _defaultSource(Installation installation, ReleaseChannel channel) {
    final binary = updaterBinary(installation.host, channel);
    return binary == null ? null : Endpoints.updaterFile(channel, binary);
  }

  /// The executable that is run; on macOS it lives inside [_target].
  String get _installedExe => installation.updaterPath;

  /// What gets replaced: the `.app` bundle on macOS, the executable elsewhere.
  String get _target => installation.updaterInstallPath;

  bool get _isBundle => installation.host.updaterBundle != null;

  File get _etagFile => File(installation.path('updater.etag'));

  String get _oldPath => '$_target.old';

  String get _stagedPath => '$_target.new';

  String get _dmgPath => installation.path('updater.dmg');

  Future<SelfUpdateResult> run(List<String> args) async {
    if (!BuildConfig.isCompiled || args.contains(skipFlag)) {
      await _deleteOld();
      return SelfUpdateResult.continueHere;
    }

    final currentExe = File(Platform.resolvedExecutable).absolute.path;
    return _isSameFile(currentExe, _installedExe) ? _updateInstalledCopy() : _installFrom(currentExe);
  }

  Future<SelfUpdateResult> _updateInstalledCopy() async {
    await _deleteOld();
    if (!await _downloadLatest()) return SelfUpdateResult.continueHere;
    await _relaunch();
    return SelfUpdateResult.updated;
  }

  Future<SelfUpdateResult> _installFrom(String currentExe) async {
    await installation.create();
    final downloaded = await _downloadLatest();
    if (!downloaded && !await File(_installedExe).exists()) await _installCopyOf(currentExe);
    await _relaunch();
    return SelfUpdateResult.installed;
  }

  Future<void> _installCopyOf(String exe) async {
    await _delete(_stagedPath);
    final bundle = _isBundle ? enclosingAppBundle(exe) : null;
    if (bundle != null) {
      final ditto = await Process.run('ditto', [bundle, _stagedPath]);
      if (ditto.exitCode != 0) throw UpdaterException('ditto failed: ${ditto.stderr}');
    } else if (_isBundle) {
      // A bare binary on macOS (not started from the .app): wrap it.
      final staged = _stagedExe;
      await File(staged).parent.create(recursive: true);
      await File(exe).copy(staged);
    } else {
      await File(exe).copy(_stagedPath);
    }
    await _swapIn();
    await _writeEtag(null);
  }

  String get _stagedExe => _isBundle ? p.join(_stagedPath, 'Contents', 'MacOS', installation.host.updaterExe) : _stagedPath;

  Future<bool> _downloadLatest() async {
    final source = this.source;
    if (source == null) return false;
    final etag = await File(_installedExe).exists() ? await _readEtag() : null;
    final client = HttpClient()..connectionTimeout = _checkTimeout;

    try {
      await _delete(_stagedPath);
      final result = await downloadFile(client, source, _isBundle ? _dmgPath : _stagedPath, ifNoneMatch: etag);
      if (result.notModified) return false;
      if (_isBundle) await copyAppFromDmg(_dmgPath, _stagedPath);
      if (!await File(_stagedExe).exists()) throw const UpdaterException('Downloaded updater has no executable.');
      await _swapIn();
      await _writeEtag(result.etag);
      return true;
    } catch (_) {
      await _delete(_stagedPath);
      return false;
    } finally {
      client.close(force: true);
      if (_isBundle) await _delete(_dmgPath);
    }
  }

  Future<void> _swapIn() async {
    if (FileSystemEntity.typeSync(_target) != FileSystemEntityType.notFound) {
      await _deleteOld();
      await _rename(_target, _oldPath);
    }
    await _rename(_stagedPath, _target);
    await chmod('755', _installedExe);
    if (_isBundle) await Process.run('xattr', ['-rd', 'com.apple.quarantine', _target]);
  }

  Future<void> _relaunch() async {
    await Process.start(_installedExe, const [skipFlag], workingDirectory: installation.dir, mode: ProcessStartMode.detached);
  }

  static bool _isSameFile(String a, String b) {
    String resolve(String path) {
      try {
        return File(path).resolveSymbolicLinksSync();
      } on FileSystemException {
        return File(path).absolute.path;
      }
    }

    return p.equals(resolve(a), resolve(b));
  }

  Future<void> _deleteOld() => _delete(_oldPath);

  static Future<void> _rename(String from, String to) async {
    if (await FileSystemEntity.isDirectory(from)) {
      await Directory(from).rename(to);
    } else {
      await File(from).rename(to);
    }
  }

  static Future<void> _delete(String path) async {
    try {
      switch (FileSystemEntity.typeSync(path, followLinks: false)) {
        case FileSystemEntityType.notFound:
          return;
        case FileSystemEntityType.directory:
          await Directory(path).delete(recursive: true);
        default:
          await File(path).delete();
      }
    } on FileSystemException catch (_) {}
  }

  Future<String?> _readEtag() async {
    try {
      final etag = (await _etagFile.readAsString()).trim();
      return etag.isEmpty ? null : etag;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> _writeEtag(String? etag) async {
    if (etag == null) {
      if (await _etagFile.exists()) await _etagFile.delete();
    } else {
      await _etagFile.writeAsString(etag);
    }
  }
}

/// The `.app` bundle that contains [exe] (`X.app/Contents/MacOS/exe`), or null.
String? enclosingAppBundle(String exe) {
  final macos = p.dirname(exe);
  final contents = p.dirname(macos);
  final bundle = p.dirname(contents);
  return p.basename(macos) == 'MacOS' && p.basename(contents) == 'Contents' && bundle.endsWith('.app') ? bundle : null;
}
