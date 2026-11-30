/// Revisión de los precios por cantidad de una presentación, como los
/// escribe la persona. Lógica pura.
library;

/// Errores de un tramo: de la cantidad y del precio (null = está bien).
typedef ErroresTramo = ({String? cantidad, String? precio});

/// Revisa los [tramos] (cantidad mínima y precio ya convertidos; null si
/// lo escrito no es un número válido) de una presentación cuyo precio
/// normal es [precioBase] (null si aún no es válido).
List<ErroresTramo> revisarTramos(
  List<({int? cantidad, int? precio})> tramos, {
  int? precioBase,
}) {
  final vistas = <int, int>{};
  for (final (i, t) in tramos.indexed) {
    final c = t.cantidad;
    if (c != null) vistas.putIfAbsent(c, () => i);
  }
  return [
    for (final (i, t) in tramos.indexed)
      (
        cantidad: switch (t.cantidad) {
          null => 'Escribe una cantidad.',
          < 2 => 'Desde 2 en adelante.',
          final c when vistas[c] != i => 'Ya hay un precio desde $c.',
          _ => null,
        },
        precio: switch (t.precio) {
          null => 'Ej.: 45.00',
          final p when precioBase != null && p >= precioBase =>
            'Debe ser menor que el normal.',
          final p when _caroQueUnoMenor(tramos, t.cantidad, p) =>
            'Más cantidad, menor precio.',
          _ => null,
        },
      ),
  ];
}

/// `true` si hay un tramo de menor cantidad con un precio menor o igual:
/// el tramo de más cantidad nunca se aplicaría con ventaja.
bool _caroQueUnoMenor(
  List<({int? cantidad, int? precio})> tramos,
  int? cantidad,
  int precio,
) {
  if (cantidad == null) return false;
  return tramos.any(
    (o) =>
        o.cantidad != null &&
        o.precio != null &&
        o.cantidad! < cantidad &&
        o.precio! <= precio,
  );
}

/// Cuánto menos que el precio normal, en porcentaje redondeado. Null si no
/// es un descuento o falta algún dato.
int? ahorroPorcentual(int? precioBase, int? precio) {
  if (precioBase == null || precio == null || precioBase <= 0) return null;
  if (precio >= precioBase) return null;
  return ((precioBase - precio) * 100 / precioBase).round();
}
