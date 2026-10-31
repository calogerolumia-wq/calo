import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../models/esercizio_sessione.dart';
import '../../models/scheda_remota.dart';
import '../../services/schede_service.dart';
import '../../stato/fornitori.dart';
import '../../ui/app_ui.dart';
import '../../utils/navigazione.dart';
import '../schede/pagina_schede.dart';
import 'pagina_sessione_in_corso.dart';

class PaginaSessione extends ConsumerStatefulWidget {
  const PaginaSessione({super.key});

  @override
  ConsumerState<PaginaSessione> createState() => _PaginaSessioneState();
}

class _PaginaSessioneState extends ConsumerState<PaginaSessione> {
  bool _avvioInCorso = false;

  Future<void> _avviaSessioneRemota(
    BuildContext context,
    SchedaRemota scheda,
  ) async {
    if (_avvioInCorso) return;
    setState(() => _avvioInCorso = true);
    EasyLoading.show(status: 'Caricamento scheda...');

    try {
      final auth = ref.read(gestoreAutenticazione).valueOrNull;
      if (auth == null || !auth.autenticato || auth.token == null) {
        EasyLoading.dismiss();
        return;
      }

      final esercizi =
          await SchedeService(token: auth.token!).getEserciziScheda(scheda.id);

      final idSessione = await ref
          .read(gestoreSessioneAttiva.notifier)
          .avviaDaSchedaRemota(scheda, esercizi);

      EasyLoading.dismiss();
      if (!mounted) return;
      apriPagina(
        context,
        PaginaSessioneInCorso(
          sessioneId: idSessione,
          esercizi: esercizi
              .asMap()
              .entries
              .map((e) => EsercizioSessione.fromRemoto(e.value, e.key + 1))
              .toList(),
          scheda: scheda,
        ),
      );
    } catch (e) {
      EasyLoading.dismiss();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore: $e')),
      );
    } finally {
      if (mounted) setState(() => _avvioInCorso = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;

    final sessioneAsync = ref.watch(gestoreSessioneAttiva);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Allenamento'),
        centerTitle: false,
      ),
      body: Stack(
        children: [
          const GymBackground(),
          SafeArea(
            child: sessioneAsync.when(
          data: (sessione) {
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  sliver: SliverToBoxAdapter(
                    child: _IntestazioneSezione(
                      titolo: sessione != null
                          ? 'Sessione in corso'
                          : 'Avvia una sessione',
                      descrizione: sessione != null
                          ? 'Riprendi da dove hai lasciato.'
                          : 'Seleziona una scheda attiva per iniziare.',
                      icona: sessione != null ? Icons.timer : Icons.fitness_center,
                    ),
                  ),
                ),
                if (sessione != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: _CardSessioneAttiva(
                        orarioAvvio: _formattaOrario(sessione.inizio),
                        onRiprendi: () => apriPagina(
                          context,
                          PaginaSessioneInCorso(sessioneId: sessione.id),
                        ),
                      )
                          .animate()
                          .fadeIn(duration: 220.ms)
                          .slideY(begin: 0.06, end: 0, duration: 220.ms),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: _Suggerimento(
                        testo:
                        'Suggerimento: imposta una sola scheda come “Attiva” per trovarla subito qui.',
                        coloreBordo: colori.primary.withOpacity(0.18),
                        coloreSfondo: colori.primary.withOpacity(0.07),
                      ).animate().fadeIn(duration: 200.ms),
                    ),
                  ),
                if (sessione == null)
                  SliverToBoxAdapter(
                    child: const SizedBox(height: 8),
                  ),
                if (sessione == null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                    sliver: SliverToBoxAdapter(
                      child: ref.watch(fornitoreSchedeRemote).when(
                        loading: () => const Padding(
                          padding: EdgeInsets.only(top: 24),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (e, _) => _EmptyState(
                          titolo: 'Errore caricamento schede',
                          descrizione: e.toString().replaceFirst('Exception: ', ''),
                          icona: Icons.cloud_off,
                          azione: FilledButton.icon(
                            onPressed: () => ref
                                .read(fornitoreSchedeRemote.notifier)
                                .ricarica(),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Riprova'),
                          ),
                        ),
                        data: (schede) {
                          final attive = schede.where((s) => s.attiva).toList();

                          if (attive.isEmpty) {
                            return _EmptyState(
                              titolo: 'Nessuna scheda attiva',
                              descrizione:
                                  'Non hai schede attive. Contatta il tuo trainer.',
                              icona: Icons.play_circle_outline,
                              azione: FilledButton.icon(
                                onPressed: () => vaiAllaPaginaPrincipale(
                                  context,
                                  const PaginaSchede(),
                                ),
                                icon: const Icon(Icons.arrow_forward),
                                label: const Text('Vai alle schede'),
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 200.ms)
                                .slideY(begin: 0.05, end: 0, duration: 200.ms);
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Schede attive',
                                style: tema.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ...List.generate(attive.length, (index) {
                                final scheda = attive[index];
                                return _RigaSchedaRemota(
                                  scheda: scheda,
                                  inCaricamento: _avvioInCorso,
                                  onTap: () =>
                                      _avviaSessioneRemota(context, scheda),
                                )
                                    .animate()
                                    .fadeIn(
                                      duration: 220.ms,
                                      delay: (40 * index).ms,
                                    )
                                    .slideY(
                                      begin: 0.06,
                                      end: 0,
                                      duration: 220.ms,
                                      delay: (40 * index).ms,
                                    );
                              }),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
              error: (errore, _) => Center(child: Text('Errore: $errore')),
              loading: () => const Center(child: CircularProgressIndicator()),
            ),
          ),
        ],
      ),
    );
  }

  String _formattaOrario(DateTime data) {
    final ore = data.hour.toString().padLeft(2, '0');
    final minuti = data.minute.toString().padLeft(2, '0');
    return '$ore:$minuti';
  }
}

class _IntestazioneSezione extends StatelessWidget {
  const _IntestazioneSezione({
    required this.titolo,
    required this.descrizione,
    required this.icona,
  });

  final String titolo;
  final String descrizione;
  final IconData icona;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colori.primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colori.primary.withOpacity(0.18),
            ),
          ),
          child: Icon(
            icona,
            color: colori.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titolo,
                style: tema.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                descrizione,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: colori.onSurface.withOpacity(0.75),
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CardSessioneAttiva extends StatelessWidget {
  const _CardSessioneAttiva({
    required this.orarioAvvio,
    required this.onRiprendi,
  });

  final String orarioAvvio;
  final VoidCallback onRiprendi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;

    return AppCard(
      gradient: LinearGradient(
        colors: [colori.primary, const Color(0xFF2563EB)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      outlined: false,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withOpacity(0.30)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      'ATTIVA',
                      style: tema.textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const Icon(Icons.timer, color: Colors.white),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Allenamento in corso',
            style: tema.textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Avviata alle $orarioAvvio',
            style: tema.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.80),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onRiprendi,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: colori.primary,
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Riprendi sessione'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RigaSchedaRemota extends StatelessWidget {
  const _RigaSchedaRemota({
    required this.scheda,
    required this.onTap,
    required this.inCaricamento,
  });

  final SchedaRemota scheda;
  final VoidCallback onTap;
  final bool inCaricamento;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        radius: BorderRadius.circular(AppRadius.lg),
        onTap: inCaricamento ? null : onTap,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colori.primary.withOpacity(0.10),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(Icons.fitness_center_rounded,
                  color: colori.primary, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scheda.nomeScheda,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    scheda.descrizione ?? 'Allenamento personalizzato',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: colori.onSurface.withOpacity(0.55),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            inCaricamento
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: colori.onSurface.withOpacity(0.35),
                  ),
          ],
        ),
      ),
    );
  }
}

class _Suggerimento extends StatelessWidget {
  const _Suggerimento({
    required this.testo,
    required this.coloreBordo,
    required this.coloreSfondo,
  });

  final String testo;
  final Color coloreBordo;
  final Color coloreSfondo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: coloreSfondo,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: coloreBordo),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 20, color: colori.onSurface),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              testo,
              style: tema.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.titolo,
    required this.descrizione,
    required this.icona,
    required this.azione,
  });

  final String titolo;
  final String descrizione;
  final IconData icona;
  final Widget azione;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colori.primary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colori.primary.withOpacity(0.18)),
            ),
            child: Icon(icona, size: 30, color: colori.primary),
          ),
          const SizedBox(height: 14),
          Text(
            titolo,
            textAlign: TextAlign.center,
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            descrizione,
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(
              color: colori.onSurface.withOpacity(0.75),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),
          azione,
        ],
      ),
    );
  }
}
