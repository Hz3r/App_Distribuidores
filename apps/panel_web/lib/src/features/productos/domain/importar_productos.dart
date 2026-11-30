import 'package:core/core.dart';

import '../../../shared/formato.dart';

/// Importación de productos desde un Excel: lee las filas (ya como texto),
/// las revisa y arma el plan de lo que se hará. Lógica pura: no escribe.
///
/// Una fila es una presentación. Las filas con el mismo SKU (o, si no
/// tienen, el mismo nombre de producto) son un mismo producto.

/// Columnas de la plantilla, en orden. Las marcadas con `*` en
/// [columnasObligatorias] no pueden faltar en la hoja.
const columnasPlantilla = [
  'Producto',
  'Categoría',
  'Marca',
  'SKU',
  'Se cuenta en',
  'Presentación',
  'Trae',
  'Precio (S/)',
  'Disponible inicial',
];

const columnasObligatorias = [
  'Producto',
  'Presentación',
  'Trae',
  'Precio (S/)',
];

/// Qué se hará con un producto del archivo.
enum AccionImportacion {
  /// No existe: se crea con sus presentaciones.
  nuevo,

  /// Ya existe: se actualizan precios y se agregan presentaciones nuevas.
  actualiza,

  /// Ya existe y el archivo no cambia nada.
  sinCambios,
}

/// Una presentación del archivo.
class PresentacionAImportar {
  const PresentacionAImportar({
    required this.nombre,
    required this.factor,
    required this.precioCentimos,
    this.existente,
  });

  final String nombre;
  final int factor;
  final int precioCentimos;

  /// La presentación con el mismo nombre en el producto que ya existe.
  final Presentacion? existente;

  /// `true` si hay que guardarla (nueva o con otro precio).
  bool get cambia =>
      existente == null || existente!.precioBaseCentimos != precioCentimos;
}

/// Un producto del archivo y lo que se hará con él.
class ProductoAImportar {
  const ProductoAImportar({
    required this.nombre,
    required this.unidad,
    required this.presentaciones,
    required this.accion,
    required this.filas,
    this.categoria,
    this.marca,
    this.sku,
    this.disponible = 0,
    this.existente,
  });

  final String nombre;
  final String unidad;
  final String? categoria;
  final String? marca;
  final String? sku;

  /// Disponibilidad inicial, en unidades base. Solo para productos nuevos.
  final int disponible;
  final List<PresentacionAImportar> presentaciones;
  final AccionImportacion accion;
  final Producto? existente;

  /// Filas del archivo (numeradas como en Excel) de este producto.
  final List<int> filas;
}

/// Un problema en una fila del archivo.
class ErrorFila {
  const ErrorFila(this.fila, this.mensaje);

  /// Número de fila como lo muestra Excel (la primera es 1).
  final int fila;
  final String mensaje;

  @override
  String toString() => 'Fila $fila: $mensaje';
}

/// Todo lo que se hará al importar.
class PlanImportacion {
  const PlanImportacion({
    required this.productos,
    required this.errores,
    required this.categoriasNuevas,
    this.errorGeneral,
  });

  /// Productos sin errores, listos para importar (incluye los que no
  /// cambian nada, para mostrarlos).
  final List<ProductoAImportar> productos;

  /// Problemas por fila. Un producto con algún error no se importa.
  final List<ErrorFila> errores;

  /// Categorías del archivo que todavía no existen: se crean al importar.
  final List<String> categoriasNuevas;

  /// El archivo no se puede usar (por ejemplo, faltan columnas).
  final String? errorGeneral;

  int _contar(AccionImportacion a) =>
      productos.where((p) => p.accion == a).length;
  int get nuevos => _contar(AccionImportacion.nuevo);
  int get actualizados => _contar(AccionImportacion.actualiza);
  int get sinCambios => _contar(AccionImportacion.sinCambios);

  /// Productos que se van a guardar.
  List<ProductoAImportar> get aGuardar => [
    for (final p in productos)
      if (p.accion != AccionImportacion.sinCambios) p,
  ];
}

/// Fila leída del archivo, con su número.
class _Fila {
  _Fila(this.numero, this.valores);

  final int numero;
  final Map<String, String> valores;

  String texto(String columna) => valores[columna]?.trim() ?? '';
  String? opcional(String columna) {
    final t = texto(columna);
    return t.isEmpty ? null : t;
  }
}

/// Arma el plan a partir de las [filas] de la hoja (la primera con datos es
/// la de encabezados), comparando con los productos y categorías que ya
/// existen.
PlanImportacion planificarImportacion(
  List<List<String?>> filas, {
  required List<Producto> existentes,
  required List<Categoria> categorias,
}) {
  // Encabezados: la primera fila con algo escrito. Se reconocen sin
  // importar mayúsculas, tildes ni el orden de las columnas.
  final inicio = filas.indexWhere(
    (f) => f.any((c) => (c ?? '').trim().isNotEmpty),
  );
  if (inicio < 0) {
    return const PlanImportacion(
      productos: [],
      errores: [],
      categoriasNuevas: [],
      errorGeneral: 'El archivo está vacío.',
    );
  }
  final conocidas = {
    for (final c in columnasPlantilla) _clave(c): c,
    // Variantes comunes.
    _clave('Precio'): 'Precio (S/)',
    _clave('Disponible'): 'Disponible inicial',
    _clave('Unidad'): 'Se cuenta en',
  };
  final posicion = <String, int>{};
  for (final (i, encabezado) in filas[inicio].indexed) {
    final columna = conocidas[_clave(encabezado ?? '')];
    if (columna != null) posicion.putIfAbsent(columna, () => i);
  }
  final faltan = [
    for (final c in columnasObligatorias)
      if (!posicion.containsKey(c)) c,
  ];
  if (faltan.isNotEmpty) {
    return PlanImportacion(
      productos: const [],
      errores: const [],
      categoriasNuevas: const [],
      errorGeneral:
          'Faltan columnas: ${faltan.join(', ')}. Usa la plantilla para '
          'ver cómo debe ser el archivo.',
    );
  }

  final datos = <_Fila>[
    for (var i = inicio + 1; i < filas.length; i++)
      if (filas[i].any((c) => (c ?? '').trim().isNotEmpty))
        _Fila(i + 1, {
          for (final MapEntry(key: columna, value: j) in posicion.entries)
            columna: j < filas[i].length ? (filas[i][j] ?? '') : '',
        }),
  ];

  // Agrupa por producto, en el orden en que aparecen.
  final grupos = <String, List<_Fila>>{};
  for (final fila in datos) {
    final sku = fila.opcional('SKU');
    final clave = sku != null
        ? 'sku:${_clave(sku)}'
        : 'nombre:${_clave(fila.texto('Producto'))}';
    (grupos[clave] ??= []).add(fila);
  }

  final porSku = {
    for (final p in existentes)
      if (p.sku case final sku? when sku.trim().isNotEmpty) _clave(sku): p,
  };
  final porNombre = {for (final p in existentes) _clave(p.nombre): p};
  final categoriasConocidas = {
    for (final c in categorias) _clave(c.nombre): c.nombre,
  };

  final errores = <ErrorFila>[];
  final productos = <ProductoAImportar>[];
  final nuevasCategorias = <String, String>{};

  for (final grupo in grupos.values) {
    final primera = grupo.first;
    final erroresAntes = errores.length;
    final nombre = primera.texto('Producto');
    final sku = primera.opcional('SKU');
    final existente = sku != null
        ? porSku[_clave(sku)]
        : porNombre[_clave(nombre)];
    final unidad = (primera.opcional('Se cuenta en') ?? 'unidad').toLowerCase();

    int disponible = 0;
    final presentaciones = <PresentacionAImportar>[];
    final vistas = <String>{};
    for (final fila in grupo) {
      if (fila.texto('Producto').isEmpty) {
        errores.add(ErrorFila(fila.numero, 'falta el nombre del producto.'));
      }
      final nombrePresentacion = fila.texto('Presentación');
      final factor = parsearEntero(fila.texto('Trae'));
      final precio = parsearSoles(fila.texto('Precio (S/)'));
      if (nombrePresentacion.isEmpty) {
        errores.add(ErrorFila(fila.numero, 'falta la presentación.'));
      } else if (!vistas.add(_clave(nombrePresentacion))) {
        errores.add(
          ErrorFila(
            fila.numero,
            'la presentación "$nombrePresentacion" está repetida.',
          ),
        );
      }
      if (factor == null || factor < 1) {
        errores.add(
          ErrorFila(fila.numero, '"Trae" debe ser un número entero desde 1.'),
        );
      }
      if (precio == null) {
        errores.add(
          ErrorFila(fila.numero, 'el precio no es válido (ej.: 4.50).'),
        );
      }
      final disponibleTexto = fila.texto('Disponible inicial');
      if (disponibleTexto.isNotEmpty) {
        final valor = parsearEntero(disponibleTexto);
        if (valor == null) {
          errores.add(
            ErrorFila(
              fila.numero,
              '"Disponible inicial" debe ser un número entero.',
            ),
          );
        } else {
          disponible += valor;
        }
      }

      final anterior = existente?.presentaciones
          .where((p) => _clave(p.nombre) == _clave(nombrePresentacion))
          .firstOrNull;
      if (anterior != null && factor != null && anterior.factor != factor) {
        errores.add(
          ErrorFila(
            fila.numero,
            '"$nombrePresentacion" ya existe y trae ${anterior.factor}, no '
            '$factor. Cámbialo desde el producto.',
          ),
        );
      }
      if (nombrePresentacion.isNotEmpty && factor != null && precio != null) {
        presentaciones.add(
          PresentacionAImportar(
            nombre: nombrePresentacion,
            factor: factor,
            precioCentimos: precio,
            existente: anterior,
          ),
        );
      }
    }
    if (errores.length > erroresAntes) continue;

    final categoria = primera.opcional('Categoría');
    if (categoria != null &&
        !categoriasConocidas.containsKey(_clave(categoria))) {
      nuevasCategorias.putIfAbsent(_clave(categoria), () => categoria);
    }

    productos.add(
      ProductoAImportar(
        nombre: existente?.nombre ?? nombre,
        unidad: existente?.unidadBase ?? unidad,
        categoria: categoria,
        marca: primera.opcional('Marca'),
        sku: sku,
        disponible: existente == null ? disponible : 0,
        presentaciones: presentaciones,
        existente: existente,
        filas: [for (final f in grupo) f.numero],
        accion: existente == null
            ? AccionImportacion.nuevo
            : presentaciones.any((p) => p.cambia)
            ? AccionImportacion.actualiza
            : AccionImportacion.sinCambios,
      ),
    );
  }

  errores.sort((a, b) => a.fila.compareTo(b.fila));
  return PlanImportacion(
    productos: productos,
    errores: errores,
    categoriasNuevas: nuevasCategorias.values.toList(),
  );
}

String _clave(String texto) =>
    normalizarBusqueda(texto).replaceAll(RegExp(r'\s+'), ' ');
