import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/build_config.dart';
import '../core/errors.dart';
import '../core/host.dart';
import '../core/installation.dart';
import '../core/packages.dart';
import '../core/process.dart';
import '../net/http.dart';
import '../net/release_catalog.dart';
import '../platforms/macos/dmg.dart';

enum SelfUpdateResult { continueHere, installed, updated }

final class SelfUpdater {
  SelfUpdater(this.installation, {this.channel = BuildConfig.channel, this.source});

  static const skipFlag = '--skip-self-update';
  static const _checkTimeout = Duration(seconds: 5);

  final Installation installation;
  final ReleaseChannel channel;

  /// Overrides the updater listed in `/api/hashes` (tests).
  final RemoteFile? source;

  /// The latest updater and its SHA-256; null when none is published for this
  /// host, so the running binary is only relocated. On macOS a DMG whose `.app`
  /// holds the binary (see [macosUpdaterSlice]).
  Future<RemoteFile?> _latest() async {
    if (source != null) return source;
    final platform = updaterPlatform(installation.host);
    if (platform == null) return null;
    return (await fetchReleaseCatalog(channel, timeout: _checkTimeout)).updater[platform];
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

  /// Any failure (server unreachable, hash mismatch, …) keeps the current
  /// binary.
  Future<bool> _downloadLatest() async {
    final RemoteFile? latest;
    try {
      latest = await _latest();
    } catch (_) {
      return false;
    }
    if (latest == null) return false;
    final etag = await File(_installedExe).exists() ? await _readEtag() : null;
    final client = HttpClient()..connectionTimeout = _checkTimeout;

    try {
      await _delete(_stagedPath);
      final result = await downloadFile(client, latest.url, _isMacos ? _dmgPath : _stagedPath, ifNoneMatch: etag, expectedSha256: latest.sha256);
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
