import 'package:core/core.dart';

/// Quién hizo un pedido, visto desde quien lo mira.
enum TipoAutor {
  /// La propia persona.
  yo,

  /// Otra persona de la misma bodega.
  companero,

  /// Alguien del distribuidor, a nombre de la bodega.
  distribuidor,
}

/// El autor de un pedido: qué es para quien mira y, si es un compañero, su
/// [nombre] (vacío si no tiene).
typedef AutorPedido = ({TipoAutor tipo, String nombre});

/// Quién hizo el pedido creado por [creadoPor], para la persona [miPerfilId]
/// de una bodega cuyas personas son [usuarios] (`usuarios_de_mi_negocio`).
///
/// `null` si no se sabe: el pedido no guarda autor, o la lista de personas no
/// está (cargando o con error) o no incluye a quien mira (no es la de su
/// bodega). Quien no está en la lista es del distribuidor: admin y vendedor
/// son los únicos que también crean pedidos de una bodega.
///
/// Límite conocido: una persona que el distribuidor movió a otra bodega ya no
/// está en la lista, y sus pedidos anteriores se verían como "del
/// distribuidor".
AutorPedido? autorDePedido({
  required String? creadoPor,
  required String? miPerfilId,
  required List<UsuarioNegocio>? usuarios,
}) {
  if (creadoPor == null || miPerfilId == null || usuarios == null) return null;
  if (!usuarios.any((u) => u.perfilId == miPerfilId)) return null;
  if (creadoPor == miPerfilId) return (tipo: TipoAutor.yo, nombre: '');
  for (final usuario in usuarios) {
    if (usuario.perfilId == creadoPor) {
      return (tipo: TipoAutor.companero, nombre: usuario.nombre.trim());
    }
  }
  return (tipo: TipoAutor.distribuidor, nombre: '');
}

/// El autor para el detalle del pedido: "Pedido por ti", "Pedido por Ana
/// Torres" o "Pedido por tu distribuidor".
String autorEnDetalle(AutorPedido autor) => switch (autor.tipo) {
  TipoAutor.yo => 'Pedido por ti',
  TipoAutor.companero =>
    autor.nombre.isEmpty
        ? 'Pedido por otra persona de tu negocio'
        : 'Pedido por ${autor.nombre}',
  TipoAutor.distribuidor => 'Pedido por tu distribuidor',
};

/// El autor en una línea corta para la lista de pedidos: "Por Ana Torres" o
/// "Por tu distribuidor". `null` si lo hizo la propia persona: en la lista
/// solo se avisa lo que hizo otro.
String? autorEnLista(AutorPedido autor) => switch (autor.tipo) {
  TipoAutor.yo => null,
  TipoAutor.companero =>
    autor.nombre.isEmpty
        ? 'Por otra persona de tu negocio'
        : 'Por ${autor.nombre}',
  TipoAutor.distribuidor => 'Por tu distribuidor',
};
