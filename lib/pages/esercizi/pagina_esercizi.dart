import '../../ui/anatomia.dart';
import '../../utils/catalogo_anatomico.dart';
import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/esercizio_remoto.dart';
import '../../stato/fornitori.dart';
import '../../ui/app_ui.dart';

class PaginaEsercizi extends ConsumerStatefulWidget {
  const PaginaEsercizi({super.key});

  @override
  ConsumerState<PaginaEsercizi> createState() => _PaginaEserciziState();
}

class _PaginaEserciziState extends ConsumerState<PaginaEsercizi> {
  final _ricercaController = TextEditingController();
  bool _illustrazioni = false;
  String? _attrezzo;
  String? _gruppo;

  @override
  void dispose() {
    _ricercaController.dispose();
    super.dispose();
  }

  List<EsercizioRemoto> _filtra(List<EsercizioRemoto> tutti) {
    final q = _ricercaController.text.toLowerCase().trim();
    return tutti.where((e) {
      if (q.isNotEmpty &&
          !normalizza([e.nome, e.attrezzo, e.gruppoMuscolare, e.muscoloTarget]
                  .whereType<String>()
                  .join(' '))
              .contains(normalizza(q)) &&
          !(illustrazionePer(e.nome,
                      attrezzo: e.attrezzo, gruppo: e.gruppoMuscolare)
                  ?.contiene(q) ??
              false)) return false;
      if (_attrezzo != null &&
          e.attrezzo?.toUpperCase() != _attrezzo!.toUpperCase()) return false;
      if (_gruppo != null &&
          e.gruppoMuscolare?.toUpperCase() != _gruppo!.toUpperCase()) {
        return false;
      }
      return true;
    }).toList();
  }

  String _label(String s) => s
      .split('_')
      .map((w) =>
          w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final cfg = ref.watch(fornitoreConfigurazioneApp);
    if (!cfg.featureEsercizi)
      return const FeatureDisabilitata(titolo: 'Archivio esercizi');

    final asyncEsercizi = ref.watch(fornitoreEserciziRemoti);
    final tuttiEsercizi = asyncEsercizi.valueOrNull ?? [];

    final attrezzi = {
      ...tuttiEsercizi.map((e) => e.attrezzo).whereType<String>(),
      ...catalogoAnatomico.map((m) => m.attrezzo)
    }.toList()
      ..sort();
    final gruppi = {
      ...tuttiEsercizi.map((e) => e.gruppoMuscolare).whereType<String>(),
      ...catalogoAnatomico.map((m) => m.gruppo)
    }.toList()
      ..sort();
    final esercizi = _filtra(tuttiEsercizi);
    final figure = catalogoAnatomico
        .where((m) =>
            (_gruppo == null || m.gruppo == _gruppo) &&
            (_attrezzo == null || m.attrezzo == _attrezzo) &&
            m.contiene(_ricercaController.text))
        .toList();
    final attivi = [_gruppo, _attrezzo].whereType<String>().toList();
    final totale = _illustrazioni ? figure.length : esercizi.length;
    return Scaffold(
        appBar: AppBar(title: const Text('Esercizi')),
        body: SafeArea(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SearchField(
                            controller: _ricercaController,
                            onChanged: (_) => setState(() {})),
                        const SizedBox(height: 8),
                        SegmentedButton<bool>(
                            showSelectedIcon: false,
                            style: SegmentedButton.styleFrom(
                                selectedBackgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                selectedForegroundColor: Colors.white),
                            segments: const [
                              ButtonSegment(
                                  value: false, label: Text('Palestra')),
                              ButtonSegment(
                                  value: true, label: Text('Illustrazioni'))
                            ],
                            selected: {_illustrazioni},
                            onSelectionChanged: (v) =>
                                setState(() => _illustrazioni = v.first)),
                        Row(children: [
                          Expanded(
                              child: Text(
                                  !_illustrazioni && asyncEsercizi.isLoading
                                      ? 'Caricamento…'
                                      : !_illustrazioni &&
                                              asyncEsercizi.hasError
                                          ? 'Catalogo non disponibile'
                                          : '$totale ${totale == 1 ? "risultato" : "risultati"}',
                                  style:
                                      Theme.of(context).textTheme.labelLarge)),
                          TextButton.icon(
                              icon: const Icon(Icons.tune),
                              label: Text(attivi.isEmpty
                                  ? 'Filtri'
                                  : 'Filtri (${attivi.length})'),
                              onPressed: () {
                                FocusScope.of(context).unfocus();
                                String? gruppo = _gruppo, attrezzo = _attrezzo;
                                showModalBottomSheet<void>(
                                    context: context,
                                    showDragHandle: true,
                                    isScrollControlled: true,
                                    useSafeArea: true,
                                    builder: (ctx) => SafeArea(
                                        child: SingleChildScrollView(
                                            padding: const EdgeInsets.fromLTRB(
                                                20, 8, 20, 20),
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Text('Filtri',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleLarge),
                                                  const SizedBox(height: 20),
                                                  for (final f in [
                                                    (
                                                      nome: 'Muscolo',
                                                      valori: gruppi,
                                                      valore: gruppo
                                                    ),
                                                    (
                                                      nome: 'Attrezzo',
                                                      valori: attrezzi,
                                                      valore: attrezzo
                                                    )
                                                  ])
                                                    Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(
                                                                bottom: 18),
                                                        child: DropdownButtonFormField<
                                                                String>(
                                                            initialValue: f
                                                                    .valore ??
                                                                '',
                                                            isExpanded: true,
                                                            decoration: InputDecoration(
                                                                labelText:
                                                                    f.nome,
                                                                floatingLabelBehavior:
                                                                    FloatingLabelBehavior
                                                                        .always),
                                                            items: [
                                                              const DropdownMenuItem(
                                                                  value: '',
                                                                  child: Text(
                                                                      'Tutti')),
                                                              for (final v
                                                                  in f.valori)
                                                                DropdownMenuItem(
                                                                    value: v,
                                                                    child: Text(
                                                                        _label(
                                                                            v)))
                                                            ],
                                                            onChanged: (v) {
                                                              final nuovo =
                                                                  v == ''
                                                                      ? null
                                                                      : v;
                                                              if (f.nome ==
                                                                  'Muscolo') {
                                                                gruppo = nuovo;
                                                              } else {
                                                                attrezzo =
                                                                    nuovo;
                                                              }
                                                            })),
                                                  FilledButton(
                                                      onPressed: () {
                                                        setState(() {
                                                          _gruppo = gruppo;
                                                          _attrezzo = attrezzo;
                                                        });
                                                        Navigator.pop(ctx);
                                                      },
                                                      child: const Text(
                                                          'Applica filtri')),
                                                  TextButton(
                                                      onPressed: () {
                                                        setState(() {
                                                          _gruppo = null;
                                                          _attrezzo = null;
                                                        });
                                                        Navigator.pop(ctx);
                                                      },
                                                      child: const Text(
                                                          'Azzera filtri'))
                                                ]))));
                              })
                        ]),
                        if (attivi.isNotEmpty)
                          SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(children: [
                                for (final f in attivi)
                                  InputChip(
                                      label: Text(_label(f)),
                                      onDeleted: () => setState(() {
                                            if (f == _gruppo) {
                                              _gruppo = null;
                                            } else {
                                              _attrezzo = null;
                                            }
                                          }))
                              ])),
                      ])),
              Expanded(
                  child: _illustrazioni
                      ? GrigliaAnatomica(risultati: figure)
                      : asyncEsercizi.when(
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (_, __) => Center(
                              child: OutlinedButton(
                                  onPressed: () =>
                                      ref.invalidate(fornitoreEserciziRemoti),
                                  child: const Text('Riprova'))),
                          data: (_) => esercizi.isEmpty
                              ? const Center(
                                  child: Text('Nessun esercizio trovato'))
                              : ListView.builder(
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  padding: const EdgeInsets.all(14),
                                  itemCount: esercizi.length,
                                  itemBuilder: (_, i) =>
                                      _EsercizioTile(esercizio: esercizi[i]))))
            ])));
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: c.surface.withOpacity(isDark ? 0.92 : 0.96),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.outline.withOpacity(isDark ? 0.55 : 0.80)),
        boxShadow: [
          BoxShadow(
            color: c.shadow.withOpacity(isDark ? 0.10 : 0.06),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style:
            theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: 'Nome, muscolo o attrezzo',
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Cancella ricerca',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  }),
          prefixIcon: Icon(Icons.search, color: c.onSurface.withOpacity(0.70)),
          border: InputBorder.none,
          filled: false,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }
}

class _EsercizioTile extends StatelessWidget {
  const _EsercizioTile({required this.esercizio});

  final EsercizioRemoto esercizio;

  String _label(String s) => s
      .split('_')
      .map((w) =>
          w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    final immagine = FotoEsercizio(
        nome: esercizio.nome,
        url: esercizio.immagineUrl,
        gruppo: esercizio.gruppoMuscolare,
        attrezzo: esercizio.attrezzo,
        width: 96,
        height: 74);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        onTap: () => mostraEsercizio(context, esercizio.nome,
            url: esercizio.immagineUrl,
            gruppo: esercizio.gruppoMuscolare,
            attrezzo: esercizio.attrezzo,
            descrizione: esercizio.descrizione),
        padding: const EdgeInsets.all(AppSpacing.md),
        radius: BorderRadius.circular(AppRadius.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: immagine,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    nomeVisibile(esercizio.nome,
                        attrezzo: esercizio.attrezzo,
                        gruppo: esercizio.gruppoMuscolare),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Icon(Icons.zoom_in_rounded, color: c.onSurfaceVariant),
              ],
            ),
            if (esercizio.descrizione != null ||
                esercizio.muscoloTarget != null) ...[
              const SizedBox(height: 8),
              Text(
                esercizio.descrizione ?? esercizio.muscoloTarget!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.onSurface.withOpacity(0.78),
                  height: 1.35,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (esercizio.attrezzo != null)
                  _EtichettaEsercizio(testo: _label(esercizio.attrezzo!)),
                if (esercizio.gruppoMuscolare != null)
                  _EtichettaEsercizio(
                      testo: _label(esercizio.gruppoMuscolare!)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EtichettaEsercizio extends StatelessWidget {
  const _EtichettaEsercizio({required this.testo});
  final String testo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: c.surfaceVariant.withOpacity(isDark ? 0.55 : 1.0),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.outline.withOpacity(isDark ? 0.40 : 0.55)),
      ),
      child: Text(
        testo,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: c.onSurface.withOpacity(0.85),
        ),
      ),
    );
  }
}
