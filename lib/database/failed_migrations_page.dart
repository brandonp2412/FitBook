import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/settings/delete_records_button.dart';
import 'package:fit_book/settings/export_data.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

bool isDatabaseOpenError(Object error) {
  final code = RegExp(r'^SqliteException\((\d+)\)').firstMatch('$error')?[1];
  return code != null && int.parse(code) & 0xFF == 14;
}

class FailedMigrationsPage extends StatefulWidget {
  final Object error;
  final Future<void> Function() onRetry;

  const FailedMigrationsPage({
    super.key,
    required this.error,
    required this.onRetry,
  });

  @override
  State<FailedMigrationsPage> createState() => _FailedMigrationsPageState();
}

class _FailedMigrationsPageState extends State<FailedMigrationsPage> {
  final Future<String>? _databasePath = kIsWeb
      ? null
      : getApplicationDocumentsDirectory()
          .then((folder) => p.join(folder.path, 'fitbook.sqlite'));
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Future<void> _createIssue(String title) async {
    final info = await PackageInfo.fromPlatform();
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    final url = Uri(
      scheme: 'https',
      host: 'github.com',
      path: '/brandonp2412/FitBook/issues/new',
      queryParameters: {
        'title': title,
        'body': '${widget.error}\n${info.version} on $platform',
      },
    ).toString();

    await launchUrlString(url);
  }

  @override
  Widget build(BuildContext context) {
    final cannotOpen = isDatabaseOpenError(widget.error);

    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(
              cannotOpen
                  ? context.l10n.cannotOpenDatabase
                  : context.l10n.failedMigrations,
            ),
            leading: const Icon(Icons.error),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  title: Text(
                    cannotOpen
                        ? context.l10n.cannotOpenDatabaseDescription
                        : context.l10n.failedMigrationsDescription,
                  ),
                ),
                if (_databasePath != null)
                  FutureBuilder<String>(
                    future: _databasePath,
                    builder: (context, snapshot) => ListTile(
                      title: Text(context.l10n.databaseFile),
                      subtitle: SelectableText(snapshot.data ?? ''),
                    ),
                  ),
                ListTile(
                  title: Text(context.l10n.errorMessage),
                  subtitle: SelectableText(widget.error.toString()),
                ),
                const SizedBox(height: 16),
                Center(
                  child: FilledButton.icon(
                    onPressed: _retrying ? null : _retry,
                    icon: const Icon(Icons.refresh),
                    label: Text(context.l10n.tryAgain),
                  ),
                ),
                if (!cannotOpen) ...[
                  const Center(child: ExportData()),
                  Center(child: DeleteRecordsButton(pageContext: context)),
                ],
                Center(
                  child: TextButton.icon(
                    onPressed: () => _createIssue(
                      cannotOpen ? 'Cannot open database' : 'Failed migrations',
                    ),
                    label: Text(context.l10n.createIssue),
                    icon: Image.asset(
                      "assets/github-mark.png",
                      height: 24,
                      width: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
