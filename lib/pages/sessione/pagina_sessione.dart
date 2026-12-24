import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../stato/fornitori.dart';
import '../schede/pagina_dettaglio_scheda.dart';
import 'pagina_sessione_in_corso.dart';

class PaginaSessione extends ConsumerWidget {
  const PaginaSessione({super.key, this.giornoIniziale = 0});
  final int giornoIniziale;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stato = ref.watch(gestoreSessioneAttiva);
    final attiva = stato.valueOrNull;
    Widget pagina(Widget body) =>
        Scaffold(appBar: AppBar(title: const Text('Allenati')), body: body);
    if (stato.isLoading)
      return pagina(const Center(child: CircularProgressIndicator()));
    if (stato.hasError)
      return pagina(Center(
          child: OutlinedButton(
              onPressed: () => ref.invalidate(gestoreSessioneAttiva),
              child: const Text('Riprova'))));
    if (attiva != null) {
      final schede = ref.watch(fornitoreSchedeRemote).valueOrNull;
      final nome =
          schede?.where((s) => s.id == attiva.schedaId).firstOrNull?.nomeScheda;
      final db = ref.watch(fornitoreArchivioLocale);
      return pagina(ListView(padding: const EdgeInsets.all(16), children: [
        Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: const Color(0xff101110),
                borderRadius: BorderRadius.circular(20)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('ALLENAMENTO IN CORSO',
                      style: TextStyle(
                          color: Color(0xffd5ff28),
                          letterSpacing: 1.2,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Text(nome ?? 'Sessione attiva',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  StreamBuilder(
                      stream: db.guardaSerieSessione(attiva.id),
                      builder: (context, snapshot) {
                        final n = snapshot.data?.length;
                        return Text(
                            n == null
                                ? 'Riprendi da dove hai lasciato'
                                : n == 1
                                    ? '1 serie registrata'
                                    : '$n serie registrate',
                            style: const TextStyle(color: Colors.white70));
                      }),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => PaginaSessioneInCorso(
                                  sessioneId: attiva.id))),
                      label: const Text('Riprendi sessione'),
                      icon: const Icon(Icons.play_arrow))
                ]))
      ]));
    }
    if (!ref.watch(fornitoreConfigurazioneApp).featureSchede)
      return pagina(const Center(child: Text('Schede non disponibili')));
    return ref.watch(fornitoreSchedeRemote).when(
        error: (_, __) => pagina(Center(
            child: OutlinedButton(
                onPressed: () => ref.invalidate(fornitoreSchedeRemote),
                child: const Text('Riprova')))),
        loading: () => pagina(const Center(child: CircularProgressIndicator())),
        data: (lista) {
          final attive = lista.where((s) => s.avviabile).toList();
          if (attive.length == 1)
            return PaginaDettaglioScheda(
                scheda: attive.single, giornoIniziale: giornoIniziale);
          return pagina(ListView(padding: const EdgeInsets.all(16), children: [
            Text(
                attive.isEmpty
                    ? 'Nessuna scheda attiva. Contatta il tuo trainer.'
                    : 'Scegli una scheda attiva',
                style: Theme.of(context).textTheme.titleLarge),
            for (final s in attive)
              Card(
                  child: ListTile(
                      title: Text(s.nomeScheda),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  PaginaDettaglioScheda(scheda: s)))))
          ]));
        });
  }
}
