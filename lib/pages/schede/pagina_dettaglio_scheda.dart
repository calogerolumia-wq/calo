import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/esercizio_sessione.dart';
import '../../models/scheda_remota.dart';
import '../../stato/fornitori.dart';

import '../../ui/anatomia.dart';
import '../../utils/catalogo_anatomico.dart';
import '../sessione/pagina_sessione_in_corso.dart';

class PaginaDettaglioScheda extends ConsumerWidget {
  const PaginaDettaglioScheda(
      {super.key,
      required this.scheda,
      this.consultazione = false,
      this.giornoIniziale = 0});
  final int giornoIniziale;
  final SchedaRemota scheda;
  final bool consultazione;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = fornitoreEserciziSchedaRemota(scheda.id);
    final dati = ref.watch(provider);
    final titolo =
        Text(scheda.nomeScheda, maxLines: 1, overflow: TextOverflow.ellipsis);
    return dati.when(
        loading: () => Scaffold(
            appBar: AppBar(title: titolo),
            body: const Center(child: CircularProgressIndicator())),
        error: (_, __) => Scaffold(
            appBar: AppBar(title: titolo),
            body: Center(
                child: OutlinedButton(
                    onPressed: () => ref.invalidate(provider),
                    child: const Text('Riprova a caricare la scheda')))),
        data: (esercizi) {
          if (esercizi.isEmpty)
            return Scaffold(
                appBar: AppBar(title: titolo),
                body: const Center(child: Text('Nessun esercizio assegnato')));
          final gruppi = _raggruppaPerGiorno(esercizi);
          return DefaultTabController(
              length: gruppi.length,
              initialIndex: gruppi
                  .indexWhere((g) => g.elementi.first.giorno == giornoIniziale)
                  .clamp(0, gruppi.length - 1),
              child: Scaffold(
                appBar: AppBar(
                    title: titolo,
                    backgroundColor: Colors.white,
                    bottom: TabBar(
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        tabs: [for (final g in gruppi) Tab(text: g.nome)])),
                body: TabBarView(children: [
                  for (final g in gruppi)
                    _TabSezioneEsercizi(
                        key: PageStorageKey('${scheda.id}-${g.nome}'),
                        gruppo: g)
                ]),
                bottomNavigationBar: SafeArea(
                    top: false,
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: consultazione || !scheda.avviabile
                            ? Center(
                                heightFactor: 1,
                                child: Text(consultazione || scheda.modello
                                    ? 'Modello · Solo consultazione'
                                    : 'In archivio · Solo consultazione'))
                            : _AvvioGiornata(
                                scheda: scheda,
                                gruppi: gruppi,
                                esercizi: esercizi))),
              ));
        });
  }

  List<_GruppoSezione> _raggruppaPerGiorno(
      List<EsercizioInSchedaRemota> esercizi) {
    final mappa = <int, List<EsercizioInSchedaRemota>>{};
    for (final e in esercizi) {
      (mappa[e.giorno] ??= []).add(e);
    }
    final giorni = mappa.keys.toList()..sort();
    return giorni.map((g) {
      final nome = g == 0 ? 'Allenamento' : 'Giorno $g';
      return _GruppoSezione(nome: nome, elementi: mappa[g]!);
    }).toList();
  }
}

class _AvvioGiornata extends ConsumerStatefulWidget {
  const _AvvioGiornata(
      {required this.scheda, required this.gruppi, required this.esercizi});
  final SchedaRemota scheda;
  final List<_GruppoSezione> gruppi;
  final List<EsercizioInSchedaRemota> esercizi;
  @override
  ConsumerState<_AvvioGiornata> createState() => _AvvioGiornataState();
}

class _AvvioGiornataState extends ConsumerState<_AvvioGiornata> {
  bool attesa = false;
  Future<void> avvia(String giorno) async {
    if (attesa) return;
    setState(() => attesa = true);
    try {
      final id = await ref
          .read(gestoreSessioneAttiva.notifier)
          .avviaDaSchedaRemota(widget.scheda, widget.esercizi, sezione: giorno);
      if (!mounted) return;
      final lista = widget.esercizi.indexed
          .map((e) => EsercizioSessione.fromRemoto(e.$2, e.$1 + 1))
          .toList();
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (_) => PaginaSessioneInCorso(
                  sessioneId: id, scheda: widget.scheda, esercizi: lista)),
          (r) => r.isFirst);
    } catch (_) {
      if (mounted) {
        ref.invalidate(gestoreSessioneAttiva);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Avvio non riuscito. Controlla se hai una sessione in corso.')));
      }
    } finally {
      if (mounted) setState(() => attesa = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessione = ref.watch(gestoreSessioneAttiva);
    final controller = DefaultTabController.of(context);
    return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final g = widget.gruppi[controller.index];
          final attiva = sessione.valueOrNull;
          return FilledButton.icon(
              onPressed: attesa ||
                      sessione.isLoading ||
                      controller.indexIsChanging
                  ? null
                  : sessione.hasError
                      ? () => ref.invalidate(gestoreSessioneAttiva)
                      : attiva != null
                          ? () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) =>
                                  PaginaSessioneInCorso(sessioneId: attiva.id)))
                          : () => avvia(g.nome),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                  sessione.hasError
                      ? 'Riprova'
                      : attiva != null
                          ? 'Riprendi sessione in corso'
                          : 'Avvia ${g.nome.toLowerCase()} · ${g.elementi.length} es.',
                  textAlign: TextAlign.center));
        });
  }
}

List<Widget> _buildListaConSuperset(List<EsercizioInSchedaRemota> elementi) {
  final result = <Widget>[];
  int? lastGruppo;
  for (final e in elementi) {
    if (e.supersetGruppo != null && e.supersetGruppo != lastGruppo) {
      result.add(_SupersetHeader(gruppo: e.supersetGruppo!));
      lastGruppo = e.supersetGruppo;
    } else if (e.supersetGruppo == null) {
      lastGruppo = null;
    }
    result.add(_RigaEsercizio(elemento: e));
  }
  return result;
}

String _formatRecupero(int sec) {
  final m = sec ~/ 60;
  final s = sec % 60;
  if (m > 0 && s > 0) return '${m}m ${s}s';
  if (m > 0) return '$m min';
  return '${s}s';
}

Color _supersetColor(int gruppo) {
  const colors = [
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
  ];
  return colors[(gruppo - 1) % colors.length];
}

String _supersetLabel(int gruppo) {
  const labels = ['A', 'B', 'C', 'D'];
  return labels[(gruppo - 1) % labels.length];
}

class _GruppoSezione {
  const _GruppoSezione({required this.nome, required this.elementi});
  final String nome;
  final List<EsercizioInSchedaRemota> elementi;
}

class _TabSezioneEsercizi extends StatelessWidget {
  const _TabSezioneEsercizi({super.key, required this.gruppo});

  final _GruppoSezione gruppo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: colori.primary.withOpacity(0.07),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colori.primary.withOpacity(0.18)),
          ),
          child: Row(
            children: [
              Icon(Icons.view_agenda, color: colori.primary),
              const SizedBox(width: 10),
              Text(
                'Esercizi (${gruppo.elementi.length})',
                style: tema.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._buildListaConSuperset(gruppo.elementi),
      ],
    );
  }
}

class _SupersetHeader extends StatelessWidget {
  const _SupersetHeader({required this.gruppo});
  final int gruppo;

  @override
  Widget build(BuildContext context) {
    final colore = _supersetColor(gruppo);
    final label = _supersetLabel(gruppo);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colore.withOpacity(0.12),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: colore.withOpacity(0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.swap_horiz_rounded, size: 14, color: colore),
                const SizedBox(width: 5),
                Text(
                  'Superset $label',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colore,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
              child: Divider(color: colore.withOpacity(0.3), thickness: 1)),
        ],
      ),
    );
  }
}

class _RigaEsercizio extends StatelessWidget {
  const _RigaEsercizio({required this.elemento});

  final EsercizioInSchedaRemota elemento;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final haSuperset = elemento.supersetGruppo != null;
    final coloreSuperset =
        haSuperset ? _supersetColor(elemento.supersetGruppo!) : null;

    final ripsText = (elemento.ripetizioniSchema?.isNotEmpty == true)
        ? '${elemento.ripetizioniSchema} rip.'
        : '${elemento.ripetizioni} rip.';
    final pesoText = (elemento.pesoSchema?.isNotEmpty == true)
        ? (RegExp(r'^[0-9., /+×x-]+$').hasMatch(elemento.pesoSchema!)
            ? '${elemento.pesoSchema} kg'
            : elemento.pesoSchema!)
        : (elemento.pesoTarget != null && elemento.pesoTarget! > 0
            ? '${elemento.pesoTarget} kg'
            : null);

    return Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: haSuperset
                ? coloreSuperset!.withOpacity(0.4)
                : colori.onSurface.withOpacity(0.08),
            width: haSuperset ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => mostraEsercizio(context, elemento.nomeEsercizio,
              url: elemento.immagineUrl, gruppo: elemento.gruppoMuscolare),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (haSuperset)
                  Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: coloreSuperset,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(18),
                        bottomLeft: Radius.circular(18),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: FotoEsercizio(
                                  nome: elemento.nomeEsercizio,
                                  url: elemento.immagineUrl,
                                  gruppo: elemento.gruppoMuscolare),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nomeVisibile(elemento.nomeEsercizio,
                                        gruppo: elemento.gruppoMuscolare),
                                    style: tema.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      height: 1.1,
                                    ),
                                  ),
                                  if (elemento.gruppoMuscolare != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      elemento.gruppoMuscolare!,
                                      style: tema.textTheme.bodySmall?.copyWith(
                                        color:
                                            colori.onSurface.withOpacity(0.65),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _ChipInfo(
                                icona: Icons.repeat,
                                testo: '${elemento.serie} serie'),
                            _ChipInfo(icona: Icons.refresh, testo: ripsText),
                            if (pesoText != null)
                              _ChipInfo(icona: Icons.scale, testo: pesoText),
                            if (elemento.recuperoSecondi != null)
                              _ChipInfo(
                                icona: Icons.timer_outlined,
                                testo:
                                    _formatRecupero(elemento.recuperoSecondi!),
                              ),
                          ],
                        ),
                        if (elemento.note?.isNotEmpty == true) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.notes_rounded,
                                  size: 13,
                                  color: colori.onSurface.withOpacity(0.5)),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  elemento.note!,
                                  style: tema.textTheme.bodySmall?.copyWith(
                                    color: colori.onSurface.withOpacity(0.6),
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ));
  }
}

class _ChipInfo extends StatelessWidget {
  const _ChipInfo({required this.icona, required this.testo});

  final IconData icona;
  final String testo;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    final tema = Theme.of(context);
    final fg = colori.onSurface.withOpacity(0.75);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: colori.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: colori.onSurface.withOpacity(0.08),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icona, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            testo,
            style: tema.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
