/// Rutas de la app móvil. Única fuente de verdad para go_router.
abstract final class AppRutas {
  /// Primera pantalla sin sesión.
  static const String bienvenida = '/bienvenida';

  /// Ingreso del código de invitación; también con sesión, para sumar otro
  /// distribuidor.
  static const String codigo = '/codigo';

  /// Registro de la cuenta; recibe el código y la invitación por `extra`.
  static const String registro = '/registro';
  static const String revisaCorreo = '/revisa-correo';

  /// Ingreso con una cuenta existente; desde el registro recibe por `extra`
  /// el código por canjear al ingresar (nunca la contraseña).
  static const String auth = '/auth';
  static const String cargando = '/cargando';
  static const String errorAcceso = '/error-acceso';
  static const String sinRol = '/sin-rol';
  static const String seleccionDistribuidor = '/seleccion-distribuidor';

  /// Inicio de la bodega: primera pestaña de la barra inferior.
  static const String inicio = '/inicio';
  static const String catalogo = '/catalogo';

  /// Detalle de un producto. Vive bajo el catálogo, pero se abre por encima
  /// de la barra inferior.
  static String detalleProducto(String id) => '$catalogo/producto/$id';

  /// El carrito abierto desde el detalle de un producto: encima del detalle,
  /// para que atrás vuelva a él. Es la misma pantalla que la pestaña
  /// [carrito].
  static String carritoDesdeDetalle(String id) =>
      '${detalleProducto(id)}/carrito';
  static const String carrito = '/carrito';
  static const String pedidos = '/pedidos';

  /// Detalle del pedido [id]. Subruta de la pestaña Pedidos, con la barra
  /// inferior.
  static String detallePedido(String id) => '$pedidos/$id';

  /// "Pedido enviado": la confirmación tras crear el pedido [id]. Fuera de
  /// la barra inferior, y declarada antes que `/pedidos/:id`.
  ///
  /// Con [anterior], la confirmación avisa que era el pedido de un intento
  /// anterior y que los cambios hechos después no se incluyeron
  /// (`?anterior=1`).
  static String pedidoEnviado(String id, {bool anterior = false}) {
    final ruta = plantillaPedidoEnviado.replaceFirst(':id', id);
    return anterior ? '$ruta?$parametroAnterior=1' : ruta;
  }

  /// Parámetro de consulta de [pedidoEnviado] con el aviso del pedido
  /// anterior.
  static const String parametroAnterior = 'anterior';

  /// Patrón de [pedidoEnviado] para go_router.
  static const String plantillaPedidoEnviado = '$pedidos/enviado/:id';
  static const String perfil = '/perfil';

  /// "Datos del negocio": subruta de la pestaña Perfil, con la barra
  /// inferior. No es accesible para el repartidor.
  static const String datosNegocio = '$perfil/datos';

  /// "Pagos y deuda": subruta de la pestaña Perfil, con la barra inferior.
  /// No es accesible para el repartidor.
  static const String pagos = '$perfil/pagos';

  /// [datosNegocio] abierto desde "Cambiar" en el carrito: al guardar vuelve
  /// al carrito.
  static const String datosNegocioDesdeCarrito = '$datosNegocio?volver=carrito';

  /// "Direcciones de entrega": subruta de la pestaña Perfil. No es
  /// accesible para el repartidor.
  static const String direcciones = '$perfil/direcciones';

  /// "Usuarios del negocio": subruta de la pestaña Perfil. No es accesible
  /// para el repartidor.
  static const String usuariosNegocio = '$perfil/usuarios';

  /// "Notificaciones": se abre por encima de la barra inferior, desde la
  /// campana del inicio o desde el perfil.
  static const String notificaciones = '/notificaciones';

  /// Zona exclusiva del rol repartidor.
  static const String repartidor = '/repartidor';
}
