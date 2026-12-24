import '../../utils/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/scheda_remota.dart';
import '../../stato/fornitori.dart';
import '../../ui/app_ui.dart';
import 'pagina_dettaglio_scheda.dart';

class PaginaSchede extends ConsumerWidget {
  const PaginaSchede({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cfg = ref.watch(fornitoreConfigurazioneApp);
    if (!cfg.featureSchede) return const FeatureDisabilitata(titolo: 'Schede');
    final dati = ref.watch(fornitoreSchedeRemote);
    return Scaffold(
        appBar: AppBar(title: const Text('Le tue schede'), actions: [
          IconButton(
              tooltip: 'Aggiorna',
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.invalidate(fornitoreSchedeRemote))
        ]),
        body: dati.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(
                child: OutlinedButton(
                    onPressed: () => ref.invalidate(fornitoreSchedeRemote),
                    child: const Text('Riprova'))),
            data: (lista) {
              final attive = lista.where((s) => s.avviabile).toList();
              final archivio =
                  lista.where((s) => !s.attiva && !s.modello).toList();
              Widget voce(SchedaRemota s) => _SchedaTile(
                  scheda: s,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => PaginaDettaglioScheda(scheda: s))));
              return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    if (attive.isEmpty)
                      const AppCard(
                          child: Text(
                              'Nessuna scheda attiva. Chiedi al trainer di assegnartene una.')),
                    for (final scheda in attive) voce(scheda),
                    if (archivio.isNotEmpty)
                      ExpansionTile(
                          leading: const Icon(Icons.inventory_2_outlined),
                          title: Text('Archivio · ${archivio.length}'),
                          children: archivio.map(voce).toList()),
                    if (cfg.featureModelliSchede)
                      ListTile(
                          leading: const Icon(Icons.layers_outlined),
                          title: const Text('Modelli del trainer'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => Scaffold(
                                      appBar:
                                          AppBar(title: const Text('Modelli')),
                                      body: const _TabModelli()))))
                  ]);
            }));
  }
}

class RiepilogoScheda extends ConsumerWidget {
  const RiepilogoScheda(this.id, {super.key, this.scuro = false});
  final int id;
  final bool scuro;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dati = ref.watch(fornitoreEserciziSchedaRemota(id));
    final lista = dati.valueOrNull;
    if (lista == null) return const SizedBox.shrink();
    final giorni = lista.map((e) => e.giorno).toSet().length;
    return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
            lista.isEmpty
                ? 'Nessun esercizio assegnato'
                : '$giorni ${giorni == 1 ? "giorno" : "giorni"}  ·  ${lista.length} ${lista.length == 1 ? "esercizio" : "esercizi"}',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: scuro
                    ? pulseLime
                    : Theme.of(context).colorScheme.secondary)));
  }
}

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
                  'Schede modello configurate dal tuo trainer. Consulta le giornate e gli esercizi.',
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
                        builder: (_) => PaginaDettaglioScheda(
                            scheda: m, consultazione: true),
                      ),
                    ),
                  ).animate().fadeIn(
                        duration: 320.ms,
                        delay: (24 * index.clamp(0, 5)).ms,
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
            color: scheda.attiva ? c.secondaryContainer : c.surface,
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
                      _StatoPill(label: 'Attiva', color: c.secondary),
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
                if (scheda.avviabile) RiepilogoScheda(scheda.id),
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
