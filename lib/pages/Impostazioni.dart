import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../stato/fornitori.dart';
import '../ui/app_ui.dart';

class Impostazioni extends ConsumerStatefulWidget {
  const Impostazioni({super.key});

  @override
  ConsumerState<Impostazioni> createState() => _impostazioniState();
}

class _impostazioniState extends ConsumerState<Impostazioni> {
  double _recuperoSecondi = 90;
  bool _vibrazioneRecupero = true;
  bool _beepRecupero = false;
  bool _memorizzaPesi = false;
  bool _inizializzato = false;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = tema.colorScheme;

    final recuperoAsync = ref.watch(fornitoreRecuperoSecondi);
    final vibrazioneAsync = ref.watch(fornitoreVibrazioneRecupero);
    final beepAsync = ref.watch(fornitoreBeepRecupero);
    final memoriaPesiAsync = ref.watch(fornitoreMemoriaPesi);
    if (!_inizializzato) {
      final recupero = recuperoAsync.asData?.value;
      final vibrazione = vibrazioneAsync.asData?.value;
      final beep = beepAsync.asData?.value;
      final memoriaPesi = memoriaPesiAsync.asData?.value;
      if (recupero != null &&
          vibrazione != null &&
          beep != null &&
          memoriaPesi != null) {
        _recuperoSecondi = recupero.toDouble();
        _vibrazioneRecupero = vibrazione;
        _beepRecupero = beep;
        _memorizzaPesi = memoriaPesi;
        _inizializzato = true;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Impostazioni')),
      body: Stack(
        children: [
          const GymBackground(),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionTitle(
                      icon: Icons.timer_outlined,
                      title: 'Timer recupero',
                      subtitle: 'Durata predefinita tra una serie e l\'altra',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Durata',
                          style: tema.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: c.onSurface.withOpacity(0.70),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: c.primary.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(999),
                            border:
                                Border.all(color: c.primary.withOpacity(0.20)),
                          ),
                          child: Text(
                            '${_recuperoSecondi.round()} s',
                            style: tema.textTheme.labelLarge?.copyWith(
                              color: c.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: c.primary,
                        inactiveTrackColor: c.surfaceVariant,
                        thumbColor: c.primary,
                        overlayColor: c.primary.withOpacity(0.12),
                        valueIndicatorColor: c.primary,
                      ),
                      child: Slider(
                        value: _recuperoSecondi,
                        min: 30,
                        max: 180,
                        divisions: 30,
                        label: '${_recuperoSecondi.round()} s',
                        onChanged: (valore) {
                          setState(() => _recuperoSecondi = valore);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
                      child: _SectionTitle(
                        icon: Icons.tune_rounded,
                        title: 'Preferenze allenamento',
                        subtitle: 'Avvisi e comportamento durante la sessione',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _SwitchRow(
                      icon: Icons.vibration_rounded,
                      label: 'Vibrazione a 10s e fine recupero',
                      value: _vibrazioneRecupero,
                      onChanged: (valore) =>
                          setState(() => _vibrazioneRecupero = valore),
                    ),
                    Divider(height: 1, indent: 16, endIndent: 16, color: c.outline),
                    _SwitchRow(
                      icon: Icons.volume_up_rounded,
                      label: 'Beep a fine recupero',
                      value: _beepRecupero,
                      onChanged: (valore) =>
                          setState(() => _beepRecupero = valore),
                    ),
                    Divider(height: 1, indent: 16, endIndent: 16, color: c.outline),
                    _SwitchRow(
                      icon: Icons.history_rounded,
                      label: 'Memorizza ultimi pesi',
                      value: _memorizzaPesi,
                      onChanged: (valore) =>
                          setState(() => _memorizzaPesi = valore),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppGradientButton(
                label: 'Salva preferenze',
                icon: Icons.check_rounded,
                expand: true,
                onPressed: () async {
                  final archivio = ref.read(fornitoreArchivioLocale);
                  await archivio.salvaRecuperoSecondi(_recuperoSecondi.round());
                  await archivio.salvaVibrazioneRecupero(_vibrazioneRecupero);
                  await archivio.salvaBeepRecupero(_beepRecupero);
                  await archivio.salvaMemorizzaUltimiPesi(_memorizzaPesi);
                  ref.invalidate(fornitoreRecuperoSecondi);
                  ref.invalidate(fornitoreVibrazioneRecupero);
                  ref.invalidate(fornitoreBeepRecupero);
                  ref.invalidate(fornitoreMemoriaPesi);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Impostazioni salvate')),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = tema.colorScheme;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: c.primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(icon, color: c.primary, size: 20),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: tema.textTheme.bodySmall?.copyWith(
                  color: c.onSurface.withOpacity(0.55),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = tema.colorScheme;

    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(icon, size: 20, color: c.onSurface.withOpacity(0.65)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                label,
                style: tema.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeColor: c.primary,
            ),
          ],
        ),
      ),
    );
  }
}
