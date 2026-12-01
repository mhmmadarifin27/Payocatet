import 'package:material_ui/material_ui.dart';

import '../core/utils/formatters.dart';

/// Dialog pengaturan budget bulanan berbasis [StatefulWidget] agar
/// [TextEditingController] baru di-dispose setelah animasi tutup dialog selesai.
Future<int?> showBudgetDialog(
  BuildContext context, {
  required int initialBudget,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _BudgetDialog(initialBudget: initialBudget),
  );
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.initialBudget});

  final int initialBudget;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialBudget > 0
          ? Formatters.formatNumber(widget.initialBudget)
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(Formatters.parseAmount(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Atur Budget Bulanan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tentukan batas pengeluaran per bulan agar progress bar otomatis mengingatkan kamu.',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            inputFormatters: [ThousandsSeparatorInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Batas Pengeluaran / Bulan',
              prefixText: 'Rp ',
              hintText: '2.500.000',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
