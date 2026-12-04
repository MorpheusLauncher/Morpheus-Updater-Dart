import '../core/build_config.dart';
import '../core/errors.dart';
import '../core/host.dart';
import '../core/installation.dart';
import '../core/packages.dart';
import '../core/process.dart';
import '../core/updater_log.dart';
import '../net/remote_versions.dart';
import '../platforms/linux/dependencies.dart';
import 'downloader.dart';
import 'launcher.dart';

const _versionCheckTimeout = Duration(seconds: 5);

final class Updater {
  Updater(this.installation, this.log, {this.channel = BuildConfig.channel}) : package = GuiPackage.forHost(installation.host);

  final Installation installation;
  final UpdaterLog log;
  final ReleaseChannel channel;
  final GuiPackage? package;

  Host get host => installation.host;

  Future<bool> run() async {
    try {
      await _updateIfNeeded();
      if (package != null) {
        await launchApp(installation, log);
      } else {
        log('Morpheus Launcher GUI is not available for this platform.');
        log('Launcher files are ready in ${installation.dir}');
      }
      return true;
    } on UpdaterException catch (e) {
      log(e.message);
    } catch (e) {
      log('Error: $e');
    }
    return false;
  }

  Future<void> _updateIfNeeded() async {
    final hasLocalInstallation = package == null ? installation.hasLauncherJars : installation.hasApp;
    if (hasLocalInstallation) {
      log('Local installation found');
      if (!await _isUpdateAvailable()) return;
    } else {
      log('First installation');
    }

    if (!await downloadAll(installation, channel, package, log)) {
      if (hasLocalInstallation) log('Update failed, launching local version...');
      return;
    }

    await _saveVersion();
    if (host.os == HostOs.linux) await _prepareLinux();
  }

  Future<bool> _isUpdateAvailable() async {
    log('Checking for updates...');
    final local = await installation.readVersion();

    final String remote;
    try {
      remote = await fetchChannelVersion(channel, timeout: _versionCheckTimeout);
    } catch (e) {
      log('Cannot verify updates ($e), launching local version...');
      return false;
    }

    if (local == null) {
      log('Update required...');
      return true;
    }
    if (local != remote) {
      log('New version available, updating...');
      return true;
    }
    log('Version is up to date!');
    return false;
  }

  Future<void> _saveVersion() async {
    log('Downloading version info...');
    try {
      final version = await fetchChannelVersion(channel);
      await installation.writeVersion(version);
      log('version.txt updated ($version)');
    } catch (e) {
      log('Warning: cannot save version.txt: $e');
    }
  }

  Future<void> _prepareLinux() async {
    if (!installation.hasApp) return;
    await ensureLinuxDependencies(log);
    await chmod('755', installation.appPath);
  }
}
