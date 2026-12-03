import 'package:core/core.dart';

/// Direcciones de entrega que una bodega puede tener además de la del
/// negocio (`docs/contrato.md`, migración 10).
const maximoDirecciones = 10;

/// Largos máximos que acepta la base.
const largoMaximoEtiqueta = 40;
const largoMaximoDireccion = 200;

/// Lee y cambia las direcciones de entrega adicionales de una bodega. La
/// bodega las escribe directo en `direcciones_entrega`; la RLS la limita a
/// las suyas.
abstract interface class DireccionesRepositorio {
  /// Las direcciones de la bodega [clienteId] en [distribuidorId], de la más
  /// antigua a la más nueva.
  Future<List<DireccionEntrega>> listar({
    required String distribuidorId,
    required String clienteId,
  });

  /// Crea una dirección y la devuelve. [referencia] en blanco se guarda
  /// como `null`.
  Future<DireccionEntrega> crear({
    required String distribuidorId,
    required String clienteId,
    required String etiqueta,
    required String direccion,
    String? referencia,
  });

  /// Cambia la dirección [id]. Lanza si la base no cambió ninguna fila.
  Future<DireccionEntrega> actualizar({
    required String id,
    required String etiqueta,
    required String direccion,
    String? referencia,
  });

  /// Borra la dirección [id]. Los pedidos ya hechos conservan su texto.
  Future<void> eliminar(String id);
}

/// Mensaje si [valor] no sirve como etiqueta; `null` si sirve.
String? validarEtiqueta(String valor) {
  final texto = valor.trim();
  if (texto.isEmpty) return 'Ponle un nombre, por ejemplo "Almacén".';
  if (texto.length > largoMaximoEtiqueta) {
    return 'Usa $largoMaximoEtiqueta caracteres como máximo.';
  }
  return null;
}

/// Mensaje si [valor] no sirve como dirección; `null` si sirve.
String? validarDireccion(String valor) {
  final texto = valor.trim();
  if (texto.isEmpty) return 'Escribe la dirección.';
  if (texto.length > largoMaximoDireccion) {
    return 'Usa $largoMaximoDireccion caracteres como máximo.';
  }
  return null;
}
