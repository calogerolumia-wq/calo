import 'package:flutter/material.dart';
import '../pages/profilo/pagina_profilo.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});
  @override
  Widget build(BuildContext context) => const Drawer(child: PaginaProfilo());
}
