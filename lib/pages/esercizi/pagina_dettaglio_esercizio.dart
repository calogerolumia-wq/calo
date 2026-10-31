import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/archivio_locale.dart';
import '../../database/converter.dart';
import '../../utils/immagini_esercizi.dart';
import '../../stato/fornitori.dart';
import '../../ui/app_ui.dart';
import '../../utils/navigazione.dart';
import 'pagina_editor_esercizio.dart';
import 'pagina_esercizi.dart';

class PaginaDettaglioEsercizio extends ConsumerWidget {
  const PaginaDettaglioEsercizio({super.key, required this.esercizioId});

  final int esercizioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final archivio = ref.watch(fornitoreArchivioLocale);
    return FutureBuilder<EserciziData?>(
      future: archivio.leggiEsercizio(esercizioId),
      builder: (context, snapshot) {
        final esercizio = snapshot.data;
        if (esercizio == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(esercizio.nome),
            actions: [
              IconButton(
                onPressed: () => apriPagina(
                  context,
                  PaginaEditorEsercizio(esercizioId: esercizio.id),
                ),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                onPressed: () => _confermaEliminazione(context, ref),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: Stack(
            children: [
              const GymBackground(),
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Builder(
                          builder: (context) {
                            final percorsoImmagine =
                                percorsoImmagineEsercizio(esercizio);
                            Widget fallback() => Container(
                                  height: 200,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  child: Icon(Icons.image,
                                      size: 48,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withOpacity(0.35)),
                                );
                            final immagine = immagineEAsset(percorsoImmagine)
                                ? Image.asset(
                                    percorsoImmagine,
                                    width: double.infinity,
                                    height: 280,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stack) => fallback(),
                                  )
                                : Image.file(
                                    File(percorsoImmagine),
                                    width: double.infinity,
                                    height: 200,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stack) => fallback(),
                                  );
                            return ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(AppRadius.xl)),
                              child: immagine,
                            );
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                esercizio.nome,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                esercizio.descrizione ??
                                    'Descrizione non disponibile',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withOpacity(0.70),
                                      height: 1.5,
                                    ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _EtichettaInfo(
                                    icona: Icons.fitness_center,
                                    testo: esercizio.attrezzo.etichetta,
                                  ),
                                  _EtichettaInfo(
                                    icona: Icons.shield,
                                    testo: esercizio.gruppoMuscolare.etichetta,
                                  ),
                                  if (esercizio.pesoObiettivo != null)
                                    _EtichettaInfo(
                                      icona: Icons.scale,
                                      testo: '${esercizio.pesoObiettivo} kg',
                                    ),
                                  if (esercizio.durataMinuti != null)
                                    _EtichettaInfo(
                                      icona: Icons.timer,
                                      testo: '${esercizio.durataMinuti} min',
                                    ),
                                  if ((esercizio.intensita ?? '').isNotEmpty)
                                    _EtichettaInfo(
                                      icona: Icons.bolt,
                                      testo: esercizio.intensita!,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if ((esercizio.obiettivi ?? '').isNotEmpty)
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SectionHeader(title: 'Obiettivi'),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            esercizio.obiettivi!,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(height: 1.5),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confermaEliminazione(BuildContext context, WidgetRef ref) async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminare esercizio?'),
        content: const Text('L\'esercizio verrà rimosso dalle schede.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    );

    if (conferma == true) {
      final archivio = ref.read(fornitoreArchivioLocale);
      await archivio.eliminaEsercizio(esercizioId);
      if (context.mounted) {
        vaiAllaPaginaPrincipale(
          context,
          const PaginaEsercizi(),
        );
      }
    }
  }
}

class _EtichettaInfo extends StatelessWidget {
  const _EtichettaInfo({required this.icona, required this.testo});

  final IconData icona;
  final String testo;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: c.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.primary.withOpacity(0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icona, size: 15, color: c.primary),
          const SizedBox(width: 6),
          Text(
            testo,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: c.primary,
                ),
          ),
        ],
      ),
    );
  }
}
