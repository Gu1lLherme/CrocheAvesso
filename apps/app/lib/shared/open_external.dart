import 'package:url_launcher/url_launcher.dart';

/// Abre uma rota fora do app Flutter (ex.: a Home estática em "/") na mesma aba.
Future<void> openSamePage(String path) =>
    launchUrl(Uri.base.resolve(path), webOnlyWindowName: '_self');
