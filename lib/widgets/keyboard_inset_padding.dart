import 'package:material_ui/material_ui.dart';

/// Mengisolasi dependensi `MediaQuery.viewInsetsOf(context)` hanya pada widget
/// `Padding` ini, sehingga seluruh [child] (Form / TextFormField) tidak ikut
/// di-rebuild berulang kali saat animasi keyboard bawaan Android naik/turun.
class KeyboardInsetPadding extends StatelessWidget {
  const KeyboardInsetPadding({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: child,
    );
  }
}

/// Spacer dinamis setinggi keyboard sistem untuk diletakkan di akhir `ListView`
/// atau `SingleChildScrollView` saat `Scaffold.resizeToAvoidBottomInset: false`.
class KeyboardInsetSpacer extends StatelessWidget {
  const KeyboardInsetSpacer({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: MediaQuery.viewInsetsOf(context).bottom);
  }
}
