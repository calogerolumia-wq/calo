import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/archivio_locale.dart';
import '../stato/fornitori.dart';
import '../ui/app_drawer.dart';
import '../ui/app_ui.dart';
import 'Impostazioni.dart';
import 'calendario/pagina_calendario_allenamenti.dart';
import 'esercizi/pagina_esercizi.dart';
import 'misure/pagina_editor_misura.dart';
import 'misure/pagina_misure.dart';
import 'schede/pagina_schede.dart';
import 'sessione/pagina_sessione.dart';
import 'sessione/pagina_sessione_in_corso.dart';

class PaginaDashboard extends ConsumerWidget {
  const PaginaDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: c.background,
      body: Stack(
        children: [
          const GymBackground(),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: _Header()),
              _pad(const _StatsStrip(), bottom: AppSpacing.lg),
              _pad(const _HeroCta(), bottom: AppSpacing.lg),
              _pad(const _QuickActionsRow(), bottom: AppSpacing.md),
              _pad(const _ProgressModule()),
              _pad(const _CalendarioModule()),
              _pad(const _MisureModule(), bottom: 96),
            ],
          ),
        ],
      ),
    );
  }

  static SliverPadding _pad(Widget child, {double bottom = AppSpacing.md}) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, bottom),
      sliver: SliverToBoxAdapter(child: child),
    );
  }
}

// ─── Header ──────────────────────────────────────────────────────────────────
// Niente blocco scuro: saluto e nome grandi direttamente sullo sfondo chiaro
// dell'app — toni calmi, tipografia come unico protagonista.

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final now = DateTime.now();
    final utente = ref.watch(fornitoreUtenteCorrente);
    final nomeParti = (utente?.nome ?? '').trim().split(RegExp(r'\s+'));
    final primoNome = nomeParti.isNotEmpty ? nomeParti.first : '';

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _CircleButton(
                  icon: Icons.menu_rounded,
                  onTap: () => Scaffold.of(context).openDrawer(),
                ),
                const Spacer(),
                _TodayPill(date: now),
                const Spacer(),
                _CircleButton(
                  icon: Icons.settings_outlined,
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute(builder: (_) => const Impostazioni()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              _saluto(now),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.onSurface.withOpacity(0.50),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              primoNome.isNotEmpty ? primoNome : _formattaDataBreve(now),
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -1.0,
                height: 1.05,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.surface.withOpacity(0.92),
            border: Border.all(color: c.outline.withOpacity(0.70)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Icon(icon, color: c.onSurface.withOpacity(0.80), size: 20),
        ),
      ),
    );
  }
}

class _TodayPill extends StatelessWidget {
  const _TodayPill({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: c.surface.withOpacity(0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.outline.withOpacity(0.70)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_today_rounded, size: 15, color: c.primary),
          const SizedBox(width: 7),
          Text(
            _formattaDataBreve(date),
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: c.onSurface.withOpacity(0.72),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stats Strip ───────────────────────────────────────────────────────────────
// Statistiche "a vista": numeri grandi su sfondo piatto, separate da linee
// sottili — nessun box, nessun colore acceso: solo tipografia.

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
          final settimana = _sessioniUltimiGiorni(sessioni, 7);
          final streak = _calcolaStreakSettimane(sessioni);

          final stats = <_StatInfo>[
            _StatInfo(valore: '$settimana', etichetta: 'Questa\nsettimana'),
            _StatInfo(
                valore: '${sessioni.length}', etichetta: 'Allenamenti\ntotali'),
            _StatInfo(valore: '$streak', etichetta: 'Settimane\ndi streak'),
          ];

          return Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  c.surface,
                  Color.alphaBlend(c.primary.withOpacity(0.055), c.surface),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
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

class _HeroCta extends ConsumerWidget {
  const _HeroCta();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessioneAsync = ref.watch(gestoreSessioneAttiva);
    return sessioneAsync
        .when(
          loading: () => _heroCard(context, child: const _HeroSkeleton()),
          error: (_, __) => _heroCard(
            context,
            child: const AppInlineBanner(
                message: 'Connessione assente: sessione non disponibile.'),
          ),
          data: (sessione) => _heroCard(
            context,
            child: sessione != null
                ? _HeroInCorso(sessione: sessione)
                : const _HeroPronto(),
          ),
        )
        .animate()
        .fadeIn(duration: 260.ms)
        .slideY(begin: 0.04, end: 0);
  }

  Widget _heroCard(BuildContext context, {required Widget child}) {
    final c = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      radius: BorderRadius.circular(AppRadius.xxl),
      gradient: LinearGradient(
        colors: [
          c.surface,
          Color.alphaBlend(c.primary.withOpacity(0.075), c.surface),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: child,
    );
  }
}

class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSkeleton(width: 80, height: 26, radius: 999),
        SizedBox(height: AppSpacing.sm),
        AppSkeleton(width: 220, height: 30),
        SizedBox(height: AppSpacing.xs),
        AppSkeleton(width: 160, height: 18),
        SizedBox(height: AppSpacing.md),
        AppSkeleton(width: double.infinity, height: 50, radius: AppRadius.md),
      ],
    );
  }
}

class _HeroInCorso extends StatelessWidget {
  const _HeroInCorso({required this.sessione});
  final SessioniAllenamentoData sessione;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _StatusTag(label: 'IN CORSO', color: c.primary),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Sessione attiva',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Avviata alle ${_formattaOrario(sessione.inizio)}',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppGradientButton(
          label: 'Riprendi sessione',
          icon: Icons.play_arrow_rounded,
          expand: true,
          gradient: const LinearGradient(
            colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          onPressed: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (_) => PaginaSessioneInCorso(sessioneId: sessione.id),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroPronto extends ConsumerWidget {
  const _HeroPronto();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final schedeAsync = ref.watch(fornitoreSchedeRemote);

    return schedeAsync.when(
      loading: () => const _HeroSkeleton(),
      error: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _StatusTag(label: 'PRONTO', color: c.tertiary),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Allenamento libero',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppGradientButton(
            label: 'Avvia allenamento',
            icon: Icons.play_arrow_rounded,
            expand: true,
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(builder: (_) => const PaginaSessione()),
            ),
          ),
        ],
      ),
      data: (schede) {
        if (schede.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StatusTag(label: 'NESSUNA SCHEDA', color: c.secondary),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Inizia da qui',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              Text('Sfoglia le schede disponibili per te.',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.lg),
              AppGradientButton(
                label: 'Vai alle schede',
                icon: Icons.view_agenda_outlined,
                expand: true,
                gradient: LinearGradient(
                  colors: [c.secondary, const Color(0xFFF97316)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute(builder: (_) => const PaginaSchede()),
                ),
              ),
            ],
          );
        }

        final scheda = schede.first;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusTag(label: 'PRONTO', color: c.tertiary),
            const SizedBox(height: AppSpacing.sm),
            Text(
              scheda.nomeScheda,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (scheda.descrizione != null &&
                scheda.descrizione!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                scheda.descrizione!,
                style: theme.textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppGradientButton(
              label: 'Avvia allenamento',
              icon: Icons.play_arrow_rounded,
              expand: true,
              onPressed: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(builder: (_) => const PaginaSessione()),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
      ),
    );
  }
}

// ─── Quick Actions (scroll orizzontale, toni tenui) ─────────────────────────────

class _QuickActionsRow extends ConsumerWidget {
  const _QuickActionsRow();

  void _apri(BuildContext context, Widget page) {
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final cfg = ref.watch(fornitoreConfigurazioneApp);

    final items = <_ActionItem>[
      if (cfg.featureSchede)
        _ActionItem(
          title: 'Schede',
          icon: Icons.view_agenda_rounded,
          color: c.primary,
          onTap: () => _apri(context, const PaginaSchede()),
        ),
      if (cfg.featureEsercizi)
        _ActionItem(
          title: 'Esercizi',
          icon: Icons.bolt_rounded,
          color: const Color(0xFF7C3AED),
          onTap: () => _apri(context, const PaginaEsercizi()),
        ),
      _ActionItem(
        title: 'Calendario',
        icon: Icons.calendar_month_rounded,
        color: const Color(0xFF0EA5E9),
        onTap: () => _apri(context, const PaginaCalendarioAllenamenti()),
      ),
      if (cfg.featureMisurazioni)
        _ActionItem(
          title: 'Misure',
          icon: Icons.monitor_weight_rounded,
          color: c.tertiary,
          onTap: () => _apri(context, const PaginaMisure()),
        ),
    ];

    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.sm),
          child: SectionHeader(title: 'Accesso rapido'),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs),
              Expanded(child: _ActionTile(item: items[i])),
            ],
          ],
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 240.ms, delay: 40.ms)
        .slideY(begin: 0.04, end: 0);
  }
}

class _ActionItem {
  const _ActionItem({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.item});
  final _ActionItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: SizedBox(
          height: 88,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: item.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: item.color.withOpacity(0.16)),
                  ),
                  child: Icon(item.icon, color: item.color, size: 22),
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.1,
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

// ─── Progress Module ──────────────────────────────────────────────────────────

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

            if (sessioni.isEmpty) {
              return AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bar_chart_rounded,
                        size: 32, color: c.onSurface.withOpacity(0.25)),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Nessun dato ancora',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Completa un allenamento per vedere i tuoi trend.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Avvia allenamento',
                      icon: Icons.play_arrow_rounded,
                      filled: false,
                      small: true,
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute(
                            builder: (_) => const PaginaSessione()),
                      ),
                    ),
                  ],
                ),
              );
            }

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
                                          const Color(0xFF1E40AF),
                                          const Color(0xFF3B82F6),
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
            child: const Text('Vedi tutto'),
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
                        gradient: LinearGradient(
                          colors: [c.tertiary, const Color(0xFF10B981)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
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
                      color: const Color(0xFF0EA5E9),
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
