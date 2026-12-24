import 'package:fit_book/l10n/l10n.dart';
import 'package:fit_book/bottom_nav.dart';
import 'package:fit_book/settings/whats_new.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher_string.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final pkgInfo = PackageInfo.fromPlatform();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.about),
      ),
      body: AdaptivePageBody(
        maxWidth: 680,
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Image(
                image: const AssetImage('assets/about_logo.png'),
                color: Theme.of(context).colorScheme.onSurface,
                height: 120,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(context.l10n.version),
              subtitle: FutureBuilder(
                future: pkgInfo,
                builder: (context, snapshot) =>
                    Text(snapshot.data?.version ?? "1.0.0"),
              ),
              onTap: () async {
                const url =
                    'https://github.com/brandonp2412/FitBook/releases/latest';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.whatsNew),
              leading: const Icon(Icons.change_circle_outlined),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const WhatsNew(),
                ),
              ),
            ),
            ListTile(
              title: Text(context.l10n.author),
              leading: const Icon(Icons.person),
              subtitle: const Text("Brandon Dick"),
              onTap: () async {
                const url = 'https://github.com/brandonp2412';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.license),
              leading: const Icon(Icons.balance),
              subtitle: const Text("MIT"),
              onTap: () async {
                const url =
                    'https://github.com/brandonp2412/FitBook?tab=MIT-1-ov-file#readme';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.donate),
              leading: const Icon(Icons.favorite_outline),
              subtitle: Text(context.l10n.supportProject),
              onTap: () async {
                const url = 'https://github.com/sponsors/brandonp2412';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.leaveReview),
              leading: const Icon(Icons.reviews_outlined),
              subtitle: Text(context.l10n.rateOnPlayStore),
              onTap: () async {
                const url =
                    'https://play.google.com/store/apps/details?id=com.presley.fit_book';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.sourceCode),
              leading: const Icon(Icons.code),
              onTap: () async {
                const url = 'https://github.com/brandonp2412/FitBook';
                await launchUrlString(url);
              },
            ),
          ],
        ),
      ),
    );
  }
}
