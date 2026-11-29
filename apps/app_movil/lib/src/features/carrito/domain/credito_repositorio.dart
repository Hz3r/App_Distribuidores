/// Lectura de lo que una bodega debe a crédito.
abstract interface class CreditoRepositorio {
  /// Suma del saldo pendiente de los pedidos a crédito no cancelados de la
  /// bodega [clienteId] en [distribuidorId], en céntimos.
  Future<int> deuda({
    required String distribuidorId,
    required String clienteId,
  });
}
