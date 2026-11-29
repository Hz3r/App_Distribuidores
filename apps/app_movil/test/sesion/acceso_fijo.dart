import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/features/sesion/presentation/control_acceso.dart';

/// Controlador de acceso falso cuyo estado fija la prueba con [fijar]. No
/// toca `Supabase.instance`.
class ControlAccesoFijo extends ControlAcceso {
  ControlAccesoFijo(this.inicial);

  final Acceso inicial;

  /// Veces que se llamó a [refrescarMembresias].
  int refrescos = 0;

  /// Si no es null, [refrescarMembresias] lo lanza (sin cambiar el estado).
  Object? errorAlRefrescar;

  /// Si no es null, [refrescarMembresias] deja este acceso, como lo haría
  /// la lectura nueva de las membresías.
  Acceso? tras;

  /// Veces que se llamó a [cerrarSesion] y lo que devuelve.
  int cierres = 0;
  bool cierreOk = true;

  @override
  Acceso build() => inicial;

  @override
  Future<bool> cerrarSesion() async {
    cierres++;
    return cierreOk;
  }

  /// Cambia el acceso, como lo haría una carga o un cambio de sesión.
  void fijar(Acceso acceso) => state = acceso;

  @override
  Future<void> refrescarMembresias() async {
    refrescos++;
    final fallo = errorAlRefrescar;
    if (fallo != null) throw fallo;
    final nuevo = tras;
    if (nuevo != null) state = nuevo;
  }
}
