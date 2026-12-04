import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/build_config.dart';
import '../config/endpoints.dart';
import '../config/packages.dart';
import '../errors.dart';
import '../host/host.dart';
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

  /// Where the latest updater is downloaded from; null when none is published
  /// for this host, so the running binary is only relocated. On macOS a DMG
  /// whose `.app` holds the binary (see [macosUpdaterSlice]).
  final Uri? source;

  static Uri? _defaultSource(Installation installation, ReleaseChannel channel) {
    final binary = updaterBinary(installation.host, channel);
    return binary == null ? null : Endpoints.updaterFile(channel, binary);
  }

  String get _installedExe => installation.updaterPath;

  bool get _isMacos => installation.host.os == HostOs.macos;

  File get _etagFile => File(installation.path('updater.etag'));

  String get _oldPath => '$_installedExe.old';

  String get _stagedPath => '$_installedExe.new';

  String get _dmgPath => installation.path('updater.dmg');

  Future<SelfUpdateResult> run(List<String> args) async {
    if (!BuildConfig.isCompiled || args.contains(skipFlag)) {
      await _cleanUp();
      return SelfUpdateResult.continueHere;
    }

    final currentExe = File(Platform.resolvedExecutable).absolute.path;
    return _isSameFile(currentExe, _installedExe) ? _updateInstalledCopy() : _installFrom(currentExe);
  }

  Future<SelfUpdateResult> _updateInstalledCopy() async {
    await _cleanUp();
    if (!await _downloadLatest()) return SelfUpdateResult.continueHere;
    await _relaunch();
    return SelfUpdateResult.updated;
  }

  /// Not [_cleanUp]: the running binary may be inside the legacy bundle (an old
  /// installed updater that self-updated from a new DMG). The relaunched copy
  /// removes it.
  Future<SelfUpdateResult> _installFrom(String currentExe) async {
    await installation.create();
    final downloaded = await _downloadLatest();
    if (!downloaded && !await File(_installedExe).exists()) await _installCopyOf(currentExe);
    await _relaunch();
    return SelfUpdateResult.installed;
  }

  Future<void> _installCopyOf(String exe) async {
    await _delete(_stagedPath);
    await File(exe).copy(_stagedPath);
    await _swapIn();
    await _writeEtag(null);
  }

  Future<bool> _downloadLatest() async {
    final source = this.source;
    if (source == null) return false;
    final etag = await File(_installedExe).exists() ? await _readEtag() : null;
    final client = HttpClient()..connectionTimeout = _checkTimeout;

    try {
      await _delete(_stagedPath);
      final result = await downloadFile(client, source, _isMacos ? _dmgPath : _stagedPath, ifNoneMatch: etag);
      if (result.notModified) return false;
      if (_isMacos) await copyFileFromDmg(_dmgPath, p.join('Contents', 'MacOS', macosUpdaterSlice(installation.host.arch)), _stagedPath);
      if (!await File(_stagedPath).exists()) throw const UpdaterException('Downloaded updater has no executable.');
      await _swapIn();
      await _writeEtag(result.etag);
      return true;
    } catch (_) {
      await _delete(_stagedPath);
      return false;
    } finally {
      client.close(force: true);
      if (_isMacos) await _delete(_dmgPath);
    }
  }

  Future<void> _swapIn() async {
    if (await File(_installedExe).exists()) {
      await _delete(_oldPath);
      await File(_installedExe).rename(_oldPath);
    }
    await File(_stagedPath).rename(_installedExe);
    await chmod('755', _installedExe);
    if (_isMacos) await Process.run('xattr', ['-d', 'com.apple.quarantine', _installedExe]);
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

  Future<void> _cleanUp() async {
    await _delete(_oldPath);
    if (_isMacos) {
      await _delete(installation.legacyUpdaterBundlePath);
      await _delete('${installation.legacyUpdaterBundlePath}.old');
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
