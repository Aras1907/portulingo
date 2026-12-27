import 'dart:io';

import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:path_provider/path_provider.dart';

import '../logic/updater.dart';
import '../screens/settings.dart' show openLink;
import '../theme.dart';
import '../update_check.dart';
import 'chunky.dart';
import 'common.dart';

/// Looks for a newer version where this copy came from and offers it. Returns true if one was found.
/// [quiet] is the automatic check: it says nothing when there is nothing new.
Future<bool> checkForUpdates(BuildContext context, {bool quiet = false}) async {
  void none() {
    if (!quiet && context.mounted) toast(context, 'No new version found. You have $appVersion.');
  }

  if (await installedFromPlay()) {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        none();
        return false;
      }
      if (info.flexibleUpdateAllowed) {
        if (await InAppUpdate.startFlexibleUpdate() == AppUpdateResult.success) await InAppUpdate.completeFlexibleUpdate();
      } else {
        await InAppUpdate.performImmediateUpdate();
      }
      return true;
    } catch (_) {
      none();
      return false;
    }
  }
  final release = await newerRelease();
  // Not over a lesson or another popup that opened meanwhile.
  if (release == null || !context.mounted || ModalRoute.of(context)?.isCurrent != true) {
    if (release == null) none();
    return false;
  }
  await showSheet(context, (_) => UpdateSheet(release: release));
  return true;
}

class UpdateSheet extends StatefulWidget {
  final Release release;
  const UpdateSheet({super.key, required this.release});
  @override
  State<UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<UpdateSheet> {
  double? progress; // null while not downloading
  File? apk;
  String? message;

  Future<void> _update() async {
    setState(() => message = null);
    try {
      if (apk == null) {
        setState(() => progress = 0);
        final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
        final file = await downloadApk(widget.release, dir, onProgress: (p) {
          // closing the sheet cancels the download
          if (!mounted) throw const HttpException('cancelled');
          if ((p - (progress ?? 0)).abs() >= .01 || p == 1) setState(() => progress = p);
        });
        if (!mounted) return;
        setState(() {
          apk = file;
          progress = null;
        });
      }
      if (!await installApk(apk!) && mounted) {
        setState(() => message = 'Allow Portulingo to install apps, then come back and tap INSTALL.');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          progress = null;
          message = 'The update could not be downloaded. Check your connection and try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.release, mb = r.apkSize == null ? '' : ' (${(r.apkSize! / 1e6).round()} MB)';
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text('A new version is here!', style: ts(22)),
      const SizedBox(height: 8),
      Text('Portulingo ${r.version} is out$mb. You have $appVersion.', textAlign: TextAlign.center, style: ts(15, color: C.sub, w: FontWeight.w700)),
      const SizedBox(height: 16),
      if (progress != null) ...[
        LinearProgressIndicator(value: progress, minHeight: 14, color: C.green, backgroundColor: C.line, borderRadius: BorderRadius.circular(8)),
        const SizedBox(height: 8),
        Text('Downloading ${(progress! * 100).round()}%', style: ts(14, color: C.sub)),
      ] else
        BigButton(apk != null ? 'INSTALL' : r.apkUrl == null ? 'OPEN DOWNLOAD PAGE' : 'UPDATE', onTap: r.apkUrl == null ? () => openLink(r.url) : _update),
      if (message != null) ...[
        const SizedBox(height: 10),
        Text(message!, textAlign: TextAlign.center, style: ts(13, color: C.red)),
        TextButton(onPressed: () => openLink(r.url), child: Text('OPEN DOWNLOAD PAGE', style: ts(13, color: C.blue))),
      ],
      TextButton(onPressed: () => Navigator.pop(context), child: Text(progress != null ? 'CANCEL' : 'LATER', style: ts(14, color: C.blue))),
    ]);
  }
}
