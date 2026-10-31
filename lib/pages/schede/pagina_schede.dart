import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/scheda_remota.dart';
import '../../stato/fornitori.dart';
import '../../ui/app_ui.dart';
import 'pagina_dettaglio_scheda.dart';

class PaginaSchede extends ConsumerStatefulWidget {
  const PaginaSchede({super.key});

  @override
  ConsumerState<PaginaSchede> createState() => _PaginaSchedeState();
}

class _PaginaSchedeState extends ConsumerState<PaginaSchede>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _mostraAttive = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = ref.watch(fornitoreConfigurazioneApp);
    if (!cfg.featureSchede) return const FeatureDisabilitata(titolo: 'Schede');

    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          const GymBackground(),
          NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverAppBar(
                pinned: true,
                elevation: 0,
                scrolledUnderElevation: 2,
                backgroundColor: c.surface.withOpacity(0.96),
                surfaceTintColor: Colors.transparent,
                leading: const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: _BackChipSchede(),
                ),
                leadingWidth: 56,
                titleSpacing: 4,
                title: const Text('Schede'),
                actions: [
                  IconButton(
                    onPressed: () {
                      ref.read(fornitoreSchedeRemote.notifier).ricarica();
                      ref.invalidate(fornitoreModelliSchede);
                    },
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Aggiorna',
                  ),
                  const SizedBox(width: 6),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Le tue schede',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          color: c.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Consulta le schede assegnate e i modelli.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.onSurface.withOpacity(0.72),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: c.surfaceVariant.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      isScrollable: false,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: c.shadow.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      dividerColor: Colors.transparent,
                      splashBorderRadius: BorderRadius.circular(12),
                      labelColor: c.onSurface,
                      unselectedLabelColor: c.onSurface.withOpacity(0.55),
                      labelStyle: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      tabs: const [
                        Tab(height: 42, text: 'Le mie schede'),
                        Tab(height: 42, text: 'Modelli'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                _TabMieSchede(
                  mostraAttive: _mostraAttive,
                  onFiltroChanged: (v) => setState(() => _mostraAttive = v),
                ),
                const _TabModelli(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tab: Le mie schede ───────────────────────────────────────────────────────

class _TabMieSchede extends ConsumerWidget {
  const _TabMieSchede({
    required this.mostraAttive,
    required this.onFiltroChanged,
  });

  final bool mostraAttive;
  final ValueChanged<bool> onFiltroChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final schedeAsync = ref.watch(fornitoreSchedeRemote);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.sm),
              radius: BorderRadius.circular(AppRadius.xl),
              child: _FiltroSegmented(
                mostraAttive: mostraAttive,
                onChanged: onFiltroChanged,
              ),
            ),
          ),
        ),
        schedeAsync.when(
          loading: () => const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off,
                        size: 38, color: c.error.withOpacity(0.7)),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Impossibile caricare le schede',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    Text(e.toString().replaceFirst('Exception: ', ''),
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Riprova',
                      icon: Icons.refresh,
                      onPressed: () =>
                          ref.read(fornitoreSchedeRemote.notifier).ricarica(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          data: (schede) {
            final filtrate =
                mostraAttive ? schede.where((s) => s.attiva).toList() : schede;

            if (filtrate.isEmpty) {
              return SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      radius: BorderRadius.circular(AppRadius.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.view_agenda_outlined,
                              size: 34,
                              color: c.onSurface.withOpacity(0.70)),
                          const SizedBox(height: AppSpacing.sm),
                          Text('Nessuna scheda disponibile',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w900),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 6),
                          Text(
                            mostraAttive
                                ? 'Non hai schede attive. Passa su "Tutte" per vedere tutte le schede.'
                                : 'Nessuna scheda assegnata al tuo account.',
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.04, end: 0),
                  ),
                ),
              );
            }

            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 120),
              sliver: SliverList.builder(
                itemCount: filtrate.length,
                itemBuilder: (context, index) {
                  final scheda = filtrate[index];
                  return _SchedaTile(
                    scheda: scheda,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PaginaDettaglioScheda(scheda: scheda),
                      ),
                    ),
                  ).animate().fadeIn(
                        duration: 320.ms,
                        delay: (28 * index).ms,
                      );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

// ─── Tab: Modelli ─────────────────────────────────────────────────────────────

class _TabModelli extends ConsumerWidget {
  const _TabModelli();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final cfg = ref.watch(fornitoreConfigurazioneApp);

    if (!cfg.featureModelliSchede) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 48, color: c.onSurface.withOpacity(0.22)),
              const SizedBox(height: AppSpacing.md),
              Text('Modelli non disponibili',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Questa funzionalità è disabilitata per il tuo account.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: c.onSurface.withOpacity(0.54)),
              ),
            ],
          ),
        ),
      );
    }

    final modelliAsync = ref.watch(fornitoreModelliSchede);

    return modelliAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 38, color: c.error.withOpacity(0.7)),
              const SizedBox(height: AppSpacing.sm),
              Text('Impossibile caricare i modelli',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Riprova',
                icon: Icons.refresh,
                onPressed: () => ref.invalidate(fornitoreModelliSchede),
              ),
            ],
          ),
        ),
      ),
      data: (modelli) {
        if (modelli.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                radius: BorderRadius.circular(AppRadius.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.view_list_outlined,
                        size: 34, color: c.onSurface.withOpacity(0.70)),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Nessun modello disponibile',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    Text(
                      'Il tuo trainer non ha ancora pubblicato modelli di scheda.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.04, end: 0),
            ),
          );
        }

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xs),
                child: Text(
                  'Schede modello configurate dal tuo trainer. Consultale e avvia un allenamento.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.onSurface.withOpacity(0.60),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 120),
              sliver: SliverList.builder(
                itemCount: modelli.length,
                itemBuilder: (context, index) {
                  final m = modelli[index];
                  return _ModelloTile(
                    scheda: m,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PaginaDettaglioScheda(scheda: m),
                      ),
                    ),
                  ).animate().fadeIn(
                        duration: 320.ms,
                        delay: (28 * index).ms,
                      );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─── Shared widgets ───────────────────────────────────────────────────────────

class _BackChipSchede extends StatelessWidget {
  const _BackChipSchede();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    if (!Navigator.of(context).canPop()) return const SizedBox.shrink();
    return Material(
      color: c.surfaceVariant.withOpacity(0.7),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.of(context).maybePop(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.arrow_back_rounded,
              size: 20, color: c.onSurface.withOpacity(0.85)),
        ),
      ),
    );
  }
}

class _FiltroSegmented extends StatelessWidget {
  const _FiltroSegmented({required this.mostraAttive, required this.onChanged});

  final bool mostraAttive;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final style = ButtonStyle(
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      textStyle: WidgetStateProperty.all(
        theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900),
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return c.primary.withOpacity(isDark ? 0.20 : 0.14);
        }
        return Colors.transparent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return c.onSurface;
        return c.onSurface.withOpacity(0.78);
      }),
      side: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return BorderSide(
          color: selected
              ? c.primary.withOpacity(isDark ? 0.55 : 0.45)
              : c.outline.withOpacity(isDark ? 0.45 : 0.70),
          width: 1,
        );
      }),
    );

    return SegmentedButton<bool>(
      style: style,
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: true, label: Text('Attive')),
        ButtonSegment(value: false, label: Text('Tutte')),
      ],
      selected: {mostraAttive},
      onSelectionChanged: (values) => onChanged(values.first),
    );
  }
}

class _SchedaTile extends StatelessWidget {
  const _SchedaTile({required this.scheda, required this.onTap});

  final SchedaRemota scheda;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            radius: BorderRadius.circular(AppRadius.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        scheda.nomeScheda,
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w900),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (scheda.attiva)
                      _StatoPill(label: 'Attiva', color: c.primary),
                    Icon(Icons.chevron_right,
                        color: c.onSurface.withOpacity(0.40)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  scheda.descrizione ?? 'Routine personalizzata',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.onSurface.withOpacity(0.78),
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Icon(Icons.bolt_rounded,
                        size: 18, color: c.onSurface.withOpacity(0.80)),
                    const SizedBox(width: 8),
                    Text(
                      scheda.livelloDifficolta ?? 'Standard',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: c.onSurface.withOpacity(0.82),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModelloTile extends StatelessWidget {
  const _ModelloTile({required this.scheda, required this.onTap});

  final SchedaRemota scheda;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            radius: BorderRadius.circular(AppRadius.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.tertiary.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: c.tertiary.withOpacity(0.22)),
                      ),
                      child: Icon(Icons.view_list_outlined,
                          color: c.tertiary, size: 18),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        scheda.nomeScheda,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatoPill(label: 'Modello', color: c.tertiary),
                    Icon(Icons.chevron_right,
                        color: c.onSurface.withOpacity(0.40)),
                  ],
                ),
                if (scheda.descrizione != null &&
                    scheda.descrizione!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    scheda.descrizione!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.onSurface.withOpacity(0.72),
                      height: 1.35,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(Icons.bolt_rounded,
                        size: 16, color: c.onSurface.withOpacity(0.70)),
                    const SizedBox(width: 6),
                    Text(
                      scheda.livelloDifficolta ?? 'Standard',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: c.onSurface.withOpacity(0.70),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatoPill extends StatelessWidget {
  const _StatoPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.18 : 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(isDark ? 0.45 : 0.35)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
