import 'package:flutter/material.dart';

/// Tela provisória para rotas ainda não implementadas.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(child: Text('$title — em construção')),
      );
}
