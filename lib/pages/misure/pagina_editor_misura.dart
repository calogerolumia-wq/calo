import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/misurazione_remota.dart';
import '../../stato/fornitori.dart';
import '../../ui/app_ui.dart';
import '../../utils/navigazione.dart';
import 'pagina_misure.dart';

class PaginaEditorMisura extends ConsumerStatefulWidget {
  const PaginaEditorMisura({super.key});

  @override
  ConsumerState<PaginaEditorMisura> createState() => _PaginaEditorMisuraState();
}

class _PaginaEditorMisuraState extends ConsumerState<PaginaEditorMisura> {
  final _formKey = GlobalKey<FormState>();
  final _pesoController = TextEditingController();
  final _massaGrassaController = TextEditingController();
  final _pettoController = TextEditingController();
  final _vitaController = TextEditingController();
  final _cosciaController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _data = DateTime.now();

  @override
  void dispose() {
    _pesoController.dispose();
    _massaGrassaController.dispose();
    _pettoController.dispose();
    _vitaController.dispose();
    _cosciaController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Nuova misura')),
      body: Stack(
        children: [
          const GymBackground(),
          Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(title: 'Misurazione'),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        controller: _pesoController,
                        decoration: const InputDecoration(labelText: 'Peso (kg)'),
                        keyboardType: TextInputType.number,
                        validator: (valore) => valore == null || valore.isEmpty
                            ? 'Inserisci il peso'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _massaGrassaController,
                        decoration:
                            const InputDecoration(labelText: 'Massa grassa (%)'),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _pettoController,
                              decoration:
                                  const InputDecoration(labelText: 'Petto (cm)'),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: TextFormField(
                              controller: _vitaController,
                              decoration:
                                  const InputDecoration(labelText: 'Vita (cm)'),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _cosciaController,
                        decoration: const InputDecoration(labelText: 'Coscia (cm)'),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _noteController,
                        decoration: const InputDecoration(labelText: 'Note'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          side: BorderSide(color: c.outline),
                        ),
                        tileColor: c.surfaceVariant,
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text('Data'),
                        subtitle: Text(_formattaData(_data)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _selezionaData,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppGradientButton(
                  label: 'Salva misura',
                  icon: Icons.check_rounded,
                  expand: true,
                  onPressed: () => _salvaMisura(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selezionaData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 5)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (data != null) {
      setState(() => _data = data);
    }
  }

  Future<void> _salvaMisura(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;
    final peso = double.tryParse(_pesoController.text);
    if (peso == null) return;

    final misura = MisurazioneRemota(
      id: 0,
      date: _data,
      peso: peso,
      bodyFatPercent: double.tryParse(_massaGrassaController.text),
      petto: double.tryParse(_pettoController.text),
      vita: double.tryParse(_vitaController.text),
      coscia: double.tryParse(_cosciaController.text),
      note: _noteController.text.isEmpty ? null : _noteController.text,
    );

    await ref.read(fornitureMisurazioniRemote.notifier).crea(misura);
    if (context.mounted) {
      vaiAllaPaginaPrincipale(context, const PaginaMisure());
    }
  }

  String _formattaData(DateTime data) {
    return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
  }
}
