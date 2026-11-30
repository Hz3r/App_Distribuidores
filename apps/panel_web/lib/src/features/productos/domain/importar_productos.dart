import 'package:core/core.dart';

import '../../../shared/formato.dart';

/// Importación de productos desde un Excel: lee las filas (ya como texto),
/// las revisa y arma el plan de lo que se hará. Lógica pura: no escribe.
///
/// **Una fila es un producto**, que se vende por unidad (botella, kg…) a su
/// precio. Las cajas, los six packs y los precios por cantidad se
/// configuran después en el panel, producto por producto.

/// Una columna de la plantilla.
class ColumnaImportacion {
  const ColumnaImportacion(
    this.clave,
    this.encabezado, {
    this.obligatoria = false,
    this.otrosNombres = const [],
  });

  /// Nombre interno.
  final String clave;

  /// Como aparece en la plantilla.
  final String encabezado;
  final bool obligatoria;

  /// Otros encabezados que también se aceptan.
  final List<String> otrosNombres;
}

/// Columnas de la plantilla, en orden.
const columnasPlantilla = [
  ColumnaImportacion(
    'producto',
    'Producto (obligatorio)',
    obligatoria: true,
    otrosNombres: ['Nombre', 'Nombre del producto'],
  ),
  ColumnaImportacion('categoria', 'Categoría'),
  ColumnaImportacion('marca', 'Marca'),
  ColumnaImportacion('sku', 'SKU', otrosNombres: ['Código']),
  ColumnaImportacion(
    'unidad',
    'Se vende por (botella, kg…)',
    otrosNombres: ['Unidad', 'Se cuenta en'],
  ),
  ColumnaImportacion(
    'precio',
    'Precio en S/ (obligatorio)',
    obligatoria: true,
    otrosNombres: ['Precio', 'Precio (S/)', 'Precio S/'],
  ),
  ColumnaImportacion(
    'stock',
    'Stock inicial',
    otrosNombres: ['Stock', 'Disponible', 'Disponible inicial'],
  ),
];

/// Qué se hará con un producto del archivo.
enum AccionImportacion {
  /// No existe: se crea, vendiéndose por unidad.
  nuevo,

  /// Ya existe: se actualiza su precio por unidad.
  actualiza,

  /// Ya existe con ese mismo precio.
  sinCambios,
}

/// La presentación por unidad del producto (Botella, Kg…).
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

  /// La presentación por unidad del producto que ya existe.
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

  /// Stock inicial, en unidades. Solo para productos nuevos.
  final int disponible;

  /// Siempre una: la de venta por unidad.
  final List<PresentacionAImportar> presentaciones;
  final AccionImportacion accion;
  final Producto? existente;

  /// Fila del archivo (numerada como en Excel) de este producto.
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

  /// Productos sin errores (incluye los que no cambian nada, para
  /// mostrarlos).
  final List<ProductoAImportar> productos;

  /// Problemas por fila. Una fila con errores no se importa.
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

/// Arma el plan a partir de las [filas] de la hoja (la primera con datos es
/// la de encabezados), comparando con los productos y categorías que ya
/// existen.
PlanImportacion planificarImportacion(
  List<List<String?>> filas, {
  required List<Producto> existentes,
  required List<Categoria> categorias,
}) {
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

  // Encabezados: sin importar mayúsculas, tildes, lo que va entre
  // paréntesis ni el orden de las columnas.
  final conocidas = <String, String>{
    for (final c in columnasPlantilla) ...{
      _encabezado(c.encabezado): c.clave,
      for (final otro in c.otrosNombres) _encabezado(otro): c.clave,
    },
  };
  final posicion = <String, int>{};
  for (final (i, encabezado) in filas[inicio].indexed) {
    final clave = conocidas[_encabezado(encabezado ?? '')];
    if (clave != null) posicion.putIfAbsent(clave, () => i);
  }
  final faltan = [
    for (final c in columnasPlantilla)
      if (c.obligatoria && !posicion.containsKey(c.clave))
        _sinParentesis(c.encabezado),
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

  String valor(List<String?> fila, String clave) {
    final j = posicion[clave];
    if (j == null || j >= fila.length) return '';
    return (fila[j] ?? '').trim();
  }

  final porSku = {
    for (final p in existentes)
      if (p.sku case final sku? when sku.trim().isNotEmpty) _clave(sku): p,
  };
  final porNombre = {for (final p in existentes) _clave(p.nombre): p};
  final categoriasConocidas = {for (final c in categorias) _clave(c.nombre)};

  final errores = <ErrorFila>[];
  final productos = <ProductoAImportar>[];
  final nuevasCategorias = <String, String>{};
  // Dónde apareció cada producto, para avisar si se repite.
  final vistos = <String, int>{};

  for (var i = inicio + 1; i < filas.length; i++) {
    final fila = filas[i];
    if (!fila.any((c) => (c ?? '').trim().isNotEmpty)) continue;
    final numero = i + 1;
    final erroresAntes = errores.length;

    final nombre = valor(fila, 'producto');
    final skuTexto = valor(fila, 'sku');
    final sku = skuTexto.isEmpty ? null : skuTexto;
    final unidadTexto = valor(fila, 'unidad');
    final unidad = unidadTexto.isEmpty ? 'unidad' : unidadTexto.toLowerCase();
    final precio = parsearSoles(valor(fila, 'precio'));
    final stockTexto = valor(fila, 'stock');
    final stock = stockTexto.isEmpty ? 0 : parsearEntero(stockTexto);

    if (nombre.isEmpty) {
      errores.add(ErrorFila(numero, 'falta el nombre del producto.'));
    }
    if (precio == null) {
      errores.add(
        ErrorFila(
          numero,
          valor(fila, 'precio').isEmpty
              ? 'falta el precio.'
              : 'el precio no es válido (ej.: 4.50).',
        ),
      );
    }
    if (stock == null) {
      errores.add(
        ErrorFila(numero, 'el stock inicial debe ser un número entero.'),
      );
    }
    final clave = sku != null
        ? 'sku:${_clave(sku)}'
        : 'nombre:${_clave(nombre)}';
    if (nombre.isNotEmpty || sku != null) {
      if (vistos[clave] case final anterior?) {
        errores.add(
          ErrorFila(
            numero,
            'este producto ya está en la fila $anterior. Las cajas y otras '
            'formas de venta se agregan luego en el panel.',
          ),
        );
      } else {
        vistos[clave] = numero;
      }
    }

    final existente = sku != null
        ? porSku[_clave(sku)]
        : porNombre[_clave(nombre)];
    // Del producto que ya existe se actualiza su venta por unidad.
    final porUnidad = existente == null ? null : _porUnidad(existente);
    if (existente != null && porUnidad == null) {
      errores.add(
        ErrorFila(
          numero,
          '"${existente.nombre}" ya existe y no se vende por unidad. Cambia '
          'su precio desde el producto.',
        ),
      );
    }
    if (errores.length > erroresAntes) continue;

    final categoria = valor(fila, 'categoria');
    if (categoria.isNotEmpty &&
        !categoriasConocidas.contains(_clave(categoria))) {
      nuevasCategorias.putIfAbsent(_clave(categoria), () => categoria);
    }
    final marca = valor(fila, 'marca');
    final presentacion = PresentacionAImportar(
      nombre: porUnidad?.nombre ?? _capitalizar(unidad),
      factor: 1,
      precioCentimos: precio!,
      existente: porUnidad,
    );

    productos.add(
      ProductoAImportar(
        nombre: existente?.nombre ?? nombre,
        unidad: existente?.unidadBase ?? unidad,
        categoria: categoria.isEmpty ? null : categoria,
        marca: marca.isEmpty ? null : marca,
        sku: sku,
        disponible: existente == null ? stock! : 0,
        presentaciones: [presentacion],
        existente: existente,
        filas: [numero],
        accion: existente == null
            ? AccionImportacion.nuevo
            : presentacion.cambia
            ? AccionImportacion.actualiza
            : AccionImportacion.sinCambios,
      ),
    );
  }

  return PlanImportacion(
    productos: productos,
    errores: errores,
    categoriasNuevas: nuevasCategorias.values.toList(),
  );
}

/// La presentación con la que se vende por unidad (trae 1): la activa de
/// menor orden, o si no hay activas, la primera.
Presentacion? _porUnidad(Producto producto) {
  final porUnidad = [
    for (final p in producto.presentaciones)
      if (p.factor == 1) p,
  ]..sort((a, b) => a.orden.compareTo(b.orden));
  return porUnidad.where((p) => p.activo).firstOrNull ?? porUnidad.firstOrNull;
}

String _capitalizar(String texto) =>
    texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

String _sinParentesis(String texto) =>
    texto.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim();

String _encabezado(String texto) => _clave(_sinParentesis(texto));

String _clave(String texto) =>
    normalizarBusqueda(texto).replaceAll(RegExp(r'\s+'), ' ');
