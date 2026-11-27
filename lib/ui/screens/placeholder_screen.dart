import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';

/// Provisional empty screen: just its big title.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 31,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}
