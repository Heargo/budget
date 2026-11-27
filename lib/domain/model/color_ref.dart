/// A colour: an index in the current palette, or a custom ARGB value.
class ColorRef {
  const ColorRef.palette(int index) : paletteIndex = index, argb = null;
  const ColorRef.custom(int this.argb) : paletteIndex = null;

  final int? paletteIndex;
  final int? argb;

  @override
  bool operator ==(Object other) =>
      other is ColorRef &&
      other.paletteIndex == paletteIndex &&
      other.argb == argb;

  @override
  int get hashCode => Object.hash(paletteIndex, argb);
}
