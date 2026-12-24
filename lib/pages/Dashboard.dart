import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/archivio_locale.dart';
import '../stato/fornitori.dart';
import 'profilo/pagina_profilo.dart';
import '../ui/app_ui.dart';
import '../utils/tema.dart';
import '../ui/anatomia.dart';
import '../utils/catalogo_anatomico.dart';
import '../models/scheda_remota.dart';
import 'calendario/pagina_calendario_allenamenti.dart';
import 'esercizi/pagina_esercizi.dart';
import 'misure/pagina_editor_misura.dart';
import 'misure/pagina_misure.dart';
import 'schede/pagina_schede.dart';
import 'sessione/pagina_sessione.dart';
import 'sessione/pagina_sessione_in_corso.dart';

class PaginaDashboard extends ConsumerStatefulWidget {
  const PaginaDashboard({super.key});
  @override
  ConsumerState<PaginaDashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<PaginaDashboard> {
  int index = 0;
  int giorno = 0;
  void apri(int i, {int giornoIniziale = 0}) => setState(() {
        index = i;
        giorno = giornoIniziale;
      });
  @override
  Widget build(BuildContext context) {
    final cfg = ref.watch(fornitoreConfigurazioneApp);
    final attiva = ref.watch(gestoreSessioneAttiva).valueOrNull;
    if (cfg.featureSchede) {
      final attive = ref
          .watch(fornitoreSchedeRemote)
          .valueOrNull
          ?.where((s) => s.avviabile)
          .toList();
      if (attive?.length == 1)
        ref.watch(fornitoreEserciziSchedaRemota(attive!.single.id));
    }
    final pagine = <({String titolo, IconData icona, Widget pagina})>[
      (
        titolo: 'Oggi',
        icona: Icons.home_outlined,
        pagina: _Oggi(
            onAllenati: (g) => apri(2, giornoIniziale: g),
            onProfilo: () => apri(4))
      ),
      (
        titolo: 'Schede',
        icona: Icons.view_agenda_outlined,
        pagina: const PaginaSchede()
      ),
      (
        titolo: attiva == null ? 'Allenati' : 'Riprendi',
        icona: Icons.play_arrow_rounded,
        pagina: PaginaSessione(giornoIniziale: giorno)
      ),
      (
        titolo: 'Progressi',
        icona: Icons.insights_rounded,
        pagina: const _Progressi()
      ),
      (
        titolo: 'Profilo',
        icona: Icons.person_outline,
        pagina: const PaginaProfilo()
      ),
    ];
    final visibili = [
      0,
      if (cfg.featureSchede) 1,
      if (cfg.featureSchede || attiva != null) 2,
      3,
      4
    ];
    final corrente = visibili.contains(index) ? index : 0;
    return PopScope(
        canPop: corrente == 0,
        onPopInvokedWithResult: (pop, result) {
          if (!pop) apri(0);
        },
        child: Scaffold(
            body: pagine[corrente].pagina,
            bottomNavigationBar: NavigationBar(
                selectedIndex: visibili.indexOf(corrente),
                onDestinationSelected: (i) => apri(visibili[i]),
                destinations: [
                  for (final n in visibili)
                    NavigationDestination(
                        icon: Icon(pagine[n].icona), label: pagine[n].titolo)
                ])));
  }
}

class _Oggi extends ConsumerWidget {
  const _Oggi({required this.onAllenati, required this.onProfilo});
  final ValueChanged<int> onAllenati;
  final VoidCallback onProfilo;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cfg = ref.watch(fornitoreConfigurazioneApp);
    final nome =
        ref.watch(fornitoreUtenteCorrente)?.nome.trim().split(' ').first ?? '';
    final sessione = ref.watch(gestoreSessioneAttiva);
    final now = DateTime.now();
    return Scaffold(
        appBar: AppBar(
            backgroundColor: pulseInk,
            foregroundColor: Colors.white,
            centerTitle: true,
            title: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.fitness_center_rounded,
                  color: pulseLime, size: 22),
              const SizedBox(width: 8),
              Text('GymPulse',
                  style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w800))
            ]),
            actions: [
              IconButton(
                  tooltip: 'Profilo',
                  onPressed: onProfilo,
                  icon: const Icon(Icons.account_circle_outlined,
                      color: Colors.white))
            ]),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            children: [
              Text(_formattaDataBreve(now),
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              Text('${_saluto(now)} $nome',
                  style: theme.textTheme.headlineMedium),
              const SizedBox(height: 18),
              sessione.when(
                  loading: () => const AppSkeleton(height: 155),
                  error: (_, __) => OutlinedButton(
                      onPressed: () => ref.invalidate(gestoreSessioneAttiva),
                      child: const Text('Riprova a caricare la sessione')),
                  data: (attiva) {
                    if (attiva != null)
                      return _Piano(
                          titolo: 'Sessione attiva',
                          stato:
                              'IN CORSO DALLE ${_formattaOrario(attiva.inizio)}',
                          azione: 'Riprendi sessione',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PaginaSessioneInCorso(
                                      sessioneId: attiva.id))));
                    if (!cfg.featureSchede) return const SizedBox.shrink();
                    return ref.watch(fornitoreSchedeRemote).when(
                        loading: () => const AppSkeleton(height: 160),
                        error: (_, __) => OutlinedButton(
                            onPressed: () =>
                                ref.invalidate(fornitoreSchedeRemote),
                            child: const Text('Riprova a caricare le schede')),
                        data: (lista) {
                          final attive =
                              lista.where((s) => s.avviabile).toList();
                          if (attive.isEmpty)
                            return const AppCard(
                                child: Text(
                                    'Nessuna scheda attiva. Chiedi al trainer di assegnarti un programma.'));
                          final s = attive.length == 1 ? attive.single : null;
                          return _Piano(
                              titolo: s?.nomeScheda ?? 'Scegli una scheda',
                              stato: s == null
                                  ? '${attive.length} SCHEDE ATTIVE'
                                  : 'SCHEDA ATTIVA',
                              azione: s == null
                                  ? 'Scegli scheda'
                                  : 'Scegli giornata',
                              onTap: () => onAllenati(0),
                              onGiorno: onAllenati,
                              scheda: s);
                        });
                  }),
              const SizedBox(height: 20),
              if (cfg.featureEsercizi)
                AppCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: const FotoEsercizio(
                            nome: 'Squat con bilanciere',
                            width: 72,
                            height: 54),
                        title: const Text('Esercizi'),
                        subtitle: Text(
                            '${catalogoAnatomico.length} illustrazioni offline'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PaginaEsercizi())))),
              const _StatsStrip(),
            ]));
  }
}

class _Piano extends ConsumerWidget {
  const _Piano(
      {required this.titolo,
      required this.stato,
      required this.azione,
      required this.onTap,
      this.onGiorno,
      this.scheda});
  final ValueChanged<int>? onGiorno;
  final String titolo, stato, azione;
  final VoidCallback onTap;
  final SchedaRemota? scheda;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final dati = scheda == null
        ? null
        : ref.watch(fornitoreEserciziSchedaRemota(scheda!.id));
    if (dati?.isLoading == true) return const AppSkeleton(height: 300);
    final lista = dati?.valueOrNull;
    final giorni = lista?.map((e) => e.giorno).toSet().toList() ?? <int>[];
    giorni.sort();
    return AppCard(
        color: pulseInk,
        outlined: false,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(stato,
              style:
                  t.labelMedium?.copyWith(color: pulseLime, letterSpacing: 1)),
          const SizedBox(height: 8),
          Text(titolo, style: t.headlineMedium?.copyWith(color: Colors.white)),
          if (scheda != null) RiepilogoScheda(scheda!.id, scuro: true),
          if (lista != null && lista.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final giorno in giorni)
              Material(
                  color: Colors.transparent,
                  child: ListTile(
                    onTap: () => onGiorno?.call(giorno),
                    contentPadding: EdgeInsets.zero,
                    shape: const Border(top: BorderSide(color: Colors.white12)),
                    title: Text(giorno == 0 ? 'Allenamento' : 'Giorno $giorno',
                        style: t.titleMedium?.copyWith(color: Colors.white)),
                    subtitle: Text(
                        lista
                            .where((e) => e.giorno == giorno)
                            .map((e) => e.gruppoMuscolare?.toLowerCase())
                            .whereType<String>()
                            .toSet()
                            .join(' · '),
                        style: t.bodySmall?.copyWith(color: Colors.white70)),
                    trailing: const Icon(Icons.arrow_forward_rounded,
                        color: pulseLime),
                  )),
          ],
          if (lista == null) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(azione))
          ]
        ]));
  }
}

class _Progressi extends ConsumerWidget {
  const _Progressi();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cfg = ref.watch(fornitoreConfigurazioneApp);

    return Scaffold(
        appBar: AppBar(title: const Text('Progressi')),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              const _CalendarioModule(),
              const SizedBox(height: 20),
              const _ProgressModule(),
              if (cfg.featureMisurazioni) ...[
                const SizedBox(height: 20),
                const _MisureModule()
              ]
            ]));
  }
}

class _StatsStrip extends ConsumerWidget {
  const _StatsStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idUtente = ref.watch(fornitoreIdUtenteCorrente);
    if (idUtente == null) return const SizedBox.shrink();
    final archivio = ref.watch(fornitoreArchivioLocale);
    final c = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: StreamBuilder<List<SessioneCalendario>>(
        stream: archivio.guardaSessioniCompletate(idUtente),
        builder: (context, snapshot) {
          final sessioni = snapshot.data ?? [];
          if (sessioni.isEmpty) return const SizedBox.shrink();
          final settimana = _sessioniUltimiGiorni(sessioni, 7);
          final streak = _calcolaStreakSettimane(sessioni);

          final stats = <_StatInfo>[
            _StatInfo(valore: '$settimana', etichetta: 'Ultimi\n7 giorni'),
            _StatInfo(
                valore: '${sessioni.length}', etichetta: 'Allenamenti\ntotali'),
            _StatInfo(valore: '$streak', etichetta: 'Settimane\ndi fila'),
          ];

          return Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: c.outline.withOpacity(0.72)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                for (int i = 0; i < stats.length; i++) ...[
                  if (i > 0) const _StatDivider(),
                  Expanded(child: _StatCell(stat: stats[i])),
                ],
              ],
            ),
          );
        },
      ),
    ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.03, end: 0);
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      color: c.outline.withOpacity(0.6),
    );
  }
}

class _StatInfo {
  const _StatInfo({required this.valore, required this.etichetta});
  final String valore;
  final String etichetta;
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.stat});
  final _StatInfo stat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          stat.valore,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          stat.etichetta,
          style: theme.textTheme.labelSmall?.copyWith(
            color: c.onSurface.withOpacity(0.50),
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}

// ─── Hero CTA ─────────────────────────────────────────────────────────────────

const _kMesiLabel = [
  'Gen',
  'Feb',
  'Mar',
  'Apr',
  'Mag',
  'Giu',
  'Lug',
  'Ago',
  'Set',
  'Ott',
  'Nov',
  'Dic'
];

class _ProgressModule extends ConsumerWidget {
  const _ProgressModule();

  static const int _mesi = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final archivio = ref.watch(fornitoreArchivioLocale);
    final idUtente = ref.watch(fornitoreIdUtenteCorrente);
    if (idUtente == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Sessioni mensili',
          subtitle: 'Quanto ti sei allenato negli ultimi mesi',
        ),
        const SizedBox(height: AppSpacing.md),
        StreamBuilder<List<SessioneCalendario>>(
          stream: archivio.guardaSessioniCompletate(idUtente),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const AppInlineBanner(
                  message: 'Progressi non disponibili.');
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                (snapshot.data ?? []).isEmpty) {
              return const AppSkeleton(height: 220, radius: AppRadius.xl);
            }

            final sessioni = snapshot.data ?? [];

            if (sessioni.isEmpty)
              return const Text(
                  'Il grafico apparirà dopo il primo allenamento.');
            final valori = _calcolaTrendMensile(sessioni, _mesi);
            final etichette = _etichetteMesi(_mesi);
            final maxV = max(1, valori.reduce(max));
            final meseCorrente = valori.last;
            final meseScorso =
                valori.length > 1 ? valori[valori.length - 2] : 0;
            final delta = meseCorrente - meseScorso;

            return AppCard(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$meseCorrente',
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.0,
                          height: 1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Text(
                          meseCorrente == 1
                              ? 'sessione questo mese'
                              : 'sessioni questo mese',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: c.onSurface.withOpacity(0.50),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (meseScorso > 0 || meseCorrente > 0)
                        _DeltaBadge(
                            delta: delta,
                            positivo: c.tertiary,
                            negativo: c.onSurface),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    height: 150,
                    child: BarChart(
                      BarChartData(
                        maxY: maxV.toDouble() + 1,
                        alignment: BarChartAlignment.spaceAround,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: max(1, (maxV / 3).ceilToDouble()),
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: c.outline.withOpacity(0.35),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => c.onSurface,
                            tooltipRoundedRadius: 10,
                            getTooltipItem: (group, _, rod, __) =>
                                BarTooltipItem(
                              '${rod.toY.round()} ${rod.toY.round() == 1 ? 'sessione' : 'sessioni'}',
                              theme.textTheme.labelMedium!.copyWith(
                                color: c.surface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 28,
                              getTitlesWidget: (value, meta) {
                                final i = value.toInt();
                                if (i < 0 || i >= etichette.length) {
                                  return const SizedBox.shrink();
                                }
                                final isLast = i == etichette.length - 1;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    etichette[i],
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: isLast
                                          ? c.primary
                                          : c.onSurface.withOpacity(0.45),
                                      fontWeight: isLast
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(valori.length, (i) {
                          final v = valori[i];
                          final isLast = i == valori.length - 1;
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: v.toDouble(),
                                width: 22,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(7)),
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: isLast
                                      ? [
                                          const Color(0xFF526700),
                                          const Color(0xFF819F14),
                                        ]
                                      : [
                                          c.primary.withOpacity(0.28),
                                          c.primary.withOpacity(0.45),
                                        ],
                                ),
                                backDrawRodData: BackgroundBarChartRodData(
                                  show: true,
                                  toY: maxV.toDouble() + 1,
                                  color: c.surfaceVariant.withOpacity(0.5),
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 240.ms, delay: 60.ms)
        .slideY(begin: 0.04, end: 0);
  }
}

class _DeltaBadge extends StatelessWidget {
  const _DeltaBadge({
    required this.delta,
    required this.positivo,
    required this.negativo,
  });
  final int delta;
  final Color positivo;
  final Color negativo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (delta == 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: negativo.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'come il mese scorso',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: negativo.withOpacity(0.65),
          ),
        ),
      );
    }
    final isPositivo = delta > 0;
    final colore = isPositivo ? positivo : negativo.withOpacity(0.65);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colore.withOpacity(0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colore.withOpacity(0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositivo
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            size: 14,
            color: colore,
          ),
          const SizedBox(width: 4),
          Text(
            '${isPositivo ? '+' : ''}$delta vs mese scorso',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colore,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Calendario Module ────────────────────────────────────────────────────────

class _CalendarioModule extends ConsumerWidget {
  const _CalendarioModule();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final archivio = ref.watch(fornitoreArchivioLocale);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final idUtente = ref.watch(fornitoreIdUtenteCorrente);
    if (idUtente == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Ultime sessioni',
          trailing: TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                  builder: (_) => const PaginaCalendarioAllenamenti()),
            ),
            child: const Text('Calendario'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          padding: EdgeInsets.zero,
          child: StreamBuilder<List<SessioneCalendario>>(
            stream: archivio.guardaSessioniCompletate(idUtente),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child:
                      AppInlineBanner(message: 'Cronologia non disponibile.'),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  (snapshot.data ?? []).isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: AppSkeleton(height: 140, radius: AppRadius.lg),
                );
              }

              final tutte = snapshot.data ?? [];
              final list = [...tutte]..sort((a, b) {
                  final da = a.sessione.fine ?? a.sessione.inizio;
                  final db = b.sessione.fine ?? b.sessione.inizio;
                  return db.compareTo(da);
                });

              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 28, color: c.onSurface.withOpacity(0.25)),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Nessuna sessione',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Avvia il primo allenamento per popolare lo storico.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
              }

              final items = list.take(3).toList();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg,
                        AppSpacing.lg, AppSpacing.lg, AppSpacing.md),
                    child: _WeeklyActivityStrip(sessioni: tutte),
                  ),
                  Divider(height: 1, color: c.outline.withOpacity(0.5)),
                  for (int i = 0; i < items.length; i++) ...[
                    _SessionRow(
                      item: items[i],
                      onTap: () =>
                          Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute(
                            builder: (_) =>
                                const PaginaCalendarioAllenamenti()),
                      ),
                    ),
                    if (i < items.length - 1)
                      Divider(
                          height: 1,
                          indent: AppSpacing.lg + 48,
                          color: c.outline),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 240.ms, delay: 80.ms)
        .slideY(begin: 0.04, end: 0);
  }
}

// Striscia "ultimi 7 giorni": un colpo d'occhio su quando ti sei allenato.
class _WeeklyActivityStrip extends StatelessWidget {
  const _WeeklyActivityStrip({required this.sessioni});
  final List<SessioneCalendario> sessioni;

  static const _iniziali = ['L', 'M', 'M', 'G', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final now = DateTime.now();
    final oggi = DateTime(now.year, now.month, now.day);

    final giorniAttivi = sessioni.map((s) {
      final d = s.sessione.fine ?? s.sessione.inizio;
      return DateTime(d.year, d.month, d.day);
    }).toSet();

    return Row(
      children: List.generate(7, (i) {
        final giorno = oggi.subtract(Duration(days: 6 - i));
        final attivo = giorniAttivi.contains(giorno);
        final isOggi = giorno == oggi;
        return Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: attivo ? c.primary : c.surfaceVariant,
                  border: isOggi && !attivo
                      ? Border.all(color: c.primary, width: 1.5)
                      : null,
                ),
                child: attivo
                    ? Icon(Icons.check_rounded, size: 15, color: c.onPrimary)
                    : null,
              ),
              const SizedBox(height: 5),
              Text(
                _iniziali[giorno.weekday - 1],
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: isOggi ? FontWeight.w800 : FontWeight.w600,
                  color: isOggi ? c.primary : c.onSurface.withOpacity(0.40),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.item, required this.onTap});
  final SessioneCalendario item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final data = item.sessione.fine ?? item.sessione.inizio;
    final inizio = item.sessione.inizio;
    final fine = item.sessione.fine;
    final durata = fine?.difference(inizio);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    c.primary.withOpacity(0.16),
                    c.primary.withOpacity(0.08)
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(Icons.fitness_center_rounded,
                  color: c.primary, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.nomeScheda,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        '${_etichettaRelativa(data)} · ${_formattaOrario(data)}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (durata != null && durata.inMinutes > 0) ...[
                        Text(' · ', style: theme.textTheme.bodySmall),
                        Icon(Icons.timer_outlined,
                            size: 12, color: c.onSurface.withOpacity(0.40)),
                        const SizedBox(width: 2),
                        Text(
                          '${durata.inMinutes} min',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                size: 18, color: c.onSurface.withOpacity(0.28)),
          ],
        ),
      ),
    );
  }
}

// ─── Misure Module ────────────────────────────────────────────────────────────

class _MisureModule extends ConsumerWidget {
  const _MisureModule();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final archivio = ref.watch(fornitoreArchivioLocale);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final idUtente = ref.watch(fornitoreIdUtenteCorrente);
    final cfg = ref.watch(fornitoreConfigurazioneApp);
    if (idUtente == null || !cfg.featureMisurazioni)
      return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Misure corporee',
          trailing: TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(builder: (_) => const PaginaMisure()),
            ),
            child: const Text('Vedi tutto'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: StreamBuilder<List<MisurazioniData>>(
            stream: archivio.guardaMisure(idUtente),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const AppInlineBanner(
                    message: 'Misure non disponibili.');
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  (snapshot.data ?? []).isEmpty) {
                return const AppSkeleton(height: 110, radius: AppRadius.lg);
              }

              final misure = [...(snapshot.data ?? [])]
                ..sort((a, b) => b.data.compareTo(a.data));

              if (misure.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              c.tertiary.withOpacity(0.20),
                              c.tertiary.withOpacity(0.08),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Icon(Icons.monitor_weight_rounded,
                            size: 28, color: c.tertiary),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Nessuna misura ancora',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Registra peso e circonferenze per vedere qui\nil tuo andamento nel tempo.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.onSurface.withOpacity(0.55),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppGradientButton(
                        label: 'Aggiungi la prima misura',
                        icon: Icons.add_rounded,
                        onPressed: () =>
                            Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute(
                              builder: (_) => const PaginaEditorMisura()),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final last = misure.first;
              final prev = misure.length > 1 ? misure[1] : null;
              final delta = prev != null ? last.peso - prev.peso : null;

              String fmtDelta(double v) {
                final sign = v > 0 ? '+' : '';
                return '$sign${v.toStringAsFixed(1)} kg';
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        last.peso.toStringAsFixed(1),
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.0,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Text(
                          'kg',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: c.onSurface.withOpacity(0.45),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (delta != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: (delta <= 0 ? c.tertiary : c.primary)
                                .withOpacity(0.10),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: (delta <= 0 ? c.tertiary : c.primary)
                                  .withOpacity(0.20),
                            ),
                          ),
                          child: Text(
                            fmtDelta(delta),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: delta <= 0 ? c.tertiary : c.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ultima misura: ${_formattaDataBreve(last.data)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (misure.length > 1) ...[
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      height: 64,
                      width: double.infinity,
                      child: _MiniSparkline(
                        valori: <double>[
                          for (final m in misure.take(10).toList().reversed)
                            m.peso,
                        ],
                        color: (delta ?? 0) <= 0 ? c.tertiary : c.primary,
                      ),
                    ),
                  ],
                  if (last.percentualeMassaGrassa != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _MisuraRow(
                      icon: Icons.water_drop_outlined,
                      label: 'Massa grassa',
                      value:
                          '${last.percentualeMassaGrassa!.toStringAsFixed(1)}%',
                      color: const Color(0xFF42483F),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 240.ms, delay: 100.ms)
        .slideY(begin: 0.04, end: 0);
  }
}

// Mini grafico d'andamento: mostra la tendenza recente senza assi o etichette.
class _MiniSparkline extends StatelessWidget {
  const _MiniSparkline({required this.valori, required this.color});
  final List<double> valori;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (valori.length < 2) return const SizedBox.shrink();

    final minV = valori.reduce(min);
    final maxV = valori.reduce(max);
    final range = (maxV - minV).abs() < 0.5 ? 1.0 : (maxV - minV);
    final pad = range * 0.25;

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        minY: minV - pad,
        maxY: maxV + pad,
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (int i = 0; i < valori.length; i++)
                FlSpot(i.toDouble(), valori[i]),
            ],
            isCurved: true,
            curveSmoothness: 0.3,
            color: color,
            barWidth: 2.5,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, bar, index) {
                final isLast = index == valori.length - 1;
                return FlDotCirclePainter(
                  radius: isLast ? 4 : 0,
                  color: color,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [color.withOpacity(0.18), color.withOpacity(0.0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MisuraRow extends StatelessWidget {
  const _MisuraRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surfaceVariant,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: AppSpacing.sm),
          Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(value,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

String _saluto(DateTime d) {
  if (d.hour < 12) return 'Buongiorno';
  if (d.hour < 18) return 'Buon pomeriggio';
  return 'Buonasera';
}

String _formattaOrario(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String _formattaDataBreve(DateTime d) {
  const g = ['Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom'];
  const m = [
    'Gen',
    'Feb',
    'Mar',
    'Apr',
    'Mag',
    'Giu',
    'Lug',
    'Ago',
    'Set',
    'Ott',
    'Nov',
    'Dic'
  ];
  return '${g[d.weekday - 1]} ${d.day} ${m[d.month - 1]}';
}

const _kGiorniEstesi = [
  'Lunedì',
  'Martedì',
  'Mercoledì',
  'Giovedì',
  'Venerdì',
  'Sabato',
  'Domenica'
];

String _etichettaRelativa(DateTime d) {
  final now = DateTime.now();
  final oggi = DateTime(now.year, now.month, now.day);
  final giorno = DateTime(d.year, d.month, d.day);
  final diff = oggi.difference(giorno).inDays;
  if (diff == 0) return 'Oggi';
  if (diff == 1) return 'Ieri';
  if (diff < 7) return _kGiorniEstesi[d.weekday - 1];
  return _formattaDataBreve(d);
}

List<int> _calcolaTrend(List<SessioneCalendario> sessioni, int settimane) {
  final now = DateTime.now();
  final valori = List<int>.filled(settimane, 0);
  for (final s in sessioni) {
    final data = s.sessione.fine ?? s.sessione.inizio;
    final diff = now.difference(data).inDays;
    if (diff < 0) continue;
    final idx = (settimane - 1) - (diff ~/ 7);
    if (idx >= 0 && idx < settimane) valori[idx]++;
  }
  return valori;
}

List<int> _calcolaTrendMensile(List<SessioneCalendario> sessioni, int mesi) {
  final now = DateTime.now();
  final valori = List<int>.filled(mesi, 0);
  for (final s in sessioni) {
    final data = s.sessione.fine ?? s.sessione.inizio;
    final diffMesi = (now.year - data.year) * 12 + (now.month - data.month);
    if (diffMesi < 0) continue;
    final idx = (mesi - 1) - diffMesi;
    if (idx >= 0 && idx < mesi) valori[idx]++;
  }
  return valori;
}

List<String> _etichetteMesi(int mesi) {
  final now = DateTime.now();
  return List.generate(mesi, (i) {
    final offset = (mesi - 1) - i;
    var mese = now.month - offset;
    while (mese <= 0) {
      mese += 12;
    }
    return _kMesiLabel[mese - 1];
  });
}

int _sessioniUltimiGiorni(List<SessioneCalendario> sessioni, int giorni) {
  final now = DateTime.now();
  return sessioni.where((s) {
    final data = s.sessione.fine ?? s.sessione.inizio;
    final diff = now.difference(data).inDays;
    return diff >= 0 && diff < giorni;
  }).length;
}

int _calcolaStreakSettimane(List<SessioneCalendario> sessioni) {
  if (sessioni.isEmpty) return 0;
  final valori = _calcolaTrend(sessioni, 26);
  var streak = 0;
  for (var i = valori.length - 1; i >= 0; i--) {
    if (valori[i] > 0) {
      streak++;
    } else {
      break;
    }
  }
  return streak;
}
