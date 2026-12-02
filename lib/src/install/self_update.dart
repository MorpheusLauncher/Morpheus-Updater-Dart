import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/build_config.dart';
import '../config/endpoints.dart';
import '../config/packages.dart';
import '../host/process.dart';
import '../net/http.dart';
import 'installation.dart';

enum SelfUpdateResult { continueHere, installed, updated }

final class SelfUpdater {
  SelfUpdater(this.installation, {ReleaseChannel channel = BuildConfig.channel, Uri? source}) : source = source ?? Endpoints.download(channel, updaterBinary(installation.host));

  static const skipFlag = '--skip-self-update';
  static const _checkTimeout = Duration(seconds: 5);

  final Installation installation;
  final Uri source;

  String get _installedPath => installation.updaterPath;

  File get _etagFile => File(installation.path('updater.etag'));

  File get _oldBinary => File('$_installedPath.old');

  String get _stagedPath => '$_installedPath.new';

  Future<SelfUpdateResult> run(List<String> args) async {
    if (!BuildConfig.isCompiled || args.contains(skipFlag)) {
      await _deleteOldBinary();
      return SelfUpdateResult.continueHere;
    }

    final currentExe = File(Platform.resolvedExecutable).absolute.path;
    return _isSameFile(currentExe, _installedPath) ? _updateInstalledCopy() : _installFrom(currentExe);
  }

  Future<SelfUpdateResult> _updateInstalledCopy() async {
    await _deleteOldBinary();
    if (!await _downloadLatest()) return SelfUpdateResult.continueHere;
    await _relaunch();
    return SelfUpdateResult.updated;
  }

  Future<SelfUpdateResult> _installFrom(String currentExe) async {
    await installation.create();
    final downloaded = await _downloadLatest();
    if (!downloaded && !await File(_installedPath).exists()) await _installCopyOf(currentExe);
    await _relaunch();
    return SelfUpdateResult.installed;
  }

  Future<void> _installCopyOf(String exe) async {
    await File(exe).copy(_stagedPath);
    await _swapIn();
    await _writeEtag(null);
  }

  Future<bool> _downloadLatest() async {
    final etag = await File(_installedPath).exists() ? await _readEtag() : null;
    final client = HttpClient()..connectionTimeout = _checkTimeout;

    try {
      final result = await downloadFile(client, source, _stagedPath, ifNoneMatch: etag);
      if (result.notModified) return false;
      await _swapIn();
      await _writeEtag(result.etag);
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _swapIn() async {
    final installed = File(_installedPath);
    if (await installed.exists()) {
      await _deleteOldBinary();
      await installed.rename(_oldBinary.path);
    }
    await File(_stagedPath).rename(_installedPath);
    await chmod('755', _installedPath);
  }

  Future<void> _relaunch() async {
    await Process.start(_installedPath, const [skipFlag], workingDirectory: installation.dir, mode: ProcessStartMode.detached);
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

  Future<void> _deleteOldBinary() async {
    try {
      if (await _oldBinary.exists()) await _oldBinary.delete();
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
