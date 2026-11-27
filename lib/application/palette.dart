import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/palette_id.dart';
import 'providers.dart';

const paletteSettingKey = 'palette';

/// The current palette, persisted in `settings`; Pastel by default.
final paletteProvider = AsyncNotifierProvider<PaletteNotifier, PaletteId>(
  PaletteNotifier.new,
);

class PaletteNotifier extends AsyncNotifier<PaletteId> {
  @override
  Future<PaletteId> build() async {
    final stored = await ref
        .read(settingsRepositoryProvider)
        .watch(paletteSettingKey)
        .first;
    return PaletteId.values.firstWhere(
      (id) => id.name == stored,
      orElse: () => PaletteId.pastel,
    );
  }

  Future<void> select(PaletteId id) async {
    await ref.read(settingsRepositoryProvider).set(paletteSettingKey, id.name);
    state = AsyncData(id);
  }
}
