/// Messages from the API and native SDKs must not leak English or technical
/// exception details into alerts. Known messages are translated; an unknown
/// external error gets a Spanish fallback. Existing Spanish text is preserved.
String alertMessageEs(
  Object? value, {
  String fallback = 'No se pudo completar la operación. Intenta nuevamente.',
}) {
  if (value is Map) {
    for (final key in ['message', 'errors', 'error', 'msg']) {
      final nested = value[key];
      if (nested == null ||
          nested is bool ||
          nested == 'error' ||
          nested == 'failed') {
        continue;
      }
      return alertMessageEs(nested, fallback: fallback);
    }
    return alertMessageEs(value.values.toList(), fallback: fallback);
  }
  if (value is Iterable) {
    final messages = value
        .map((item) => alertMessageEs(item, fallback: fallback))
        .toSet();
    return messages.isEmpty ? fallback : messages.join('\n');
  }
  if (value == null || value is bool) return fallback;
  var message = value.toString().trim();
  if (message.isEmpty) return fallback;
  message = message.replaceFirst(
    RegExp(r'^(?:Exception|ApiException|StateError|FormatException):\s*'),
    '',
  );
  final key = message.toLowerCase().replaceAll(RegExp(r'[.!]+$'), '').trim();
  const translations = {
    'done': 'Operación completada correctamente.',
    'success': 'Operación completada correctamente.',
    'successful': 'Operación completada correctamente.',
    'added successfully': 'Agregado correctamente.',
    'updated successfully': 'Actualizado correctamente.',
    'removed successfully': 'Eliminado correctamente.',
    'deleted successfully': 'Eliminado correctamente.',
    'saved successfully': 'Guardado correctamente.',
    'out of stock': 'Agotado actualmente.',
    'store is closed': 'La tienda está cerrada.',
    'store closed': 'La tienda está cerrada.',
    'cart is empty': 'El carrito está vacío.',
    'empty cart': 'El carrito está vacío.',
    'invalid credentials': 'El correo o la contraseña no son correctos.',
    'these credentials do not match our records':
        'El correo o la contraseña no son correctos.',
    'invalid email or password': 'El correo o la contraseña no son correctos.',
    'wrong password': 'La contraseña no es correcta.',
    'user not found': 'No encontramos una cuenta con esos datos.',
    'email not found': 'No encontramos una cuenta con ese correo.',
    'invalid otp': 'El código de verificación no es válido.',
    'incorrect otp': 'El código de verificación no es correcto.',
    'otp final incorrecto': 'El código OTP final no es correcto. Confirma el código con el cliente.',
    'otp de recojo incorrecto':
        'El código de recojo del restaurante no es correcto.',
    'otp expired': 'El código de verificación venció. Solicita uno nuevo.',
    'otp sent successfully': 'Código de verificación enviado correctamente.',
    'password updated successfully': 'Contraseña actualizada correctamente.',
    'password changed successfully': 'Contraseña cambiada correctamente.',
    'passwords do not match': 'Las contraseñas no coinciden.',
    'email already exists': 'Este correo electrónico ya está registrado.',
    'the email has already been taken':
        'Este correo electrónico ya está registrado.',
    'the phone has already been taken': 'Este teléfono ya está registrado.',
    'phone already exists': 'Este teléfono ya está registrado.',
    'invalid coupon': 'El cupón no es válido.',
    'invalid coupon code': 'El código del cupón no es válido.',
    'coupon expired': 'El cupón ha vencido.',
    'coupon applied successfully': 'Cupón aplicado correctamente.',
    'invalid token': 'Tu sesión no es válida. Inicia sesión nuevamente.',
    'token expired': 'Tu sesión venció. Inicia sesión nuevamente.',
    'unauthenticated': 'Inicia sesión para continuar.',
    'unauthorized': 'No tienes autorización para realizar esta acción.',
    'forbidden': 'No tienes permiso para realizar esta acción.',
    'not found': 'No encontramos la información solicitada.',
    'too many requests':
        'Has realizado demasiados intentos. Espera un momento.',
    'internal server error':
        'El servidor tuvo un problema. Intenta nuevamente.',
    'server error': 'El servidor tuvo un problema. Intenta nuevamente.',
    'service unavailable': 'El servicio no está disponible en este momento.',
    'something went wrong': 'Ocurrió un problema. Intenta nuevamente.',
    'please try again': 'Intenta nuevamente.',
    'the given data was invalid':
        'Revisa los datos ingresados e intenta nuevamente.',
    'payment declined': 'El pago fue rechazado. Revisa tu método de pago.',
    'card declined':
        'La tarjeta fue rechazada. Prueba con otro método de pago.',
    'insufficient funds': 'La tarjeta no tiene fondos suficientes.',
    'invalid card number': 'El número de tarjeta no es válido.',
    'expired card': 'La tarjeta está vencida.',
    'order placed successfully': 'Pedido registrado correctamente.',
    'order cancelled': 'Pedido cancelado correctamente.',
    'order canceled': 'Pedido cancelado correctamente.',
    'your order has been cancelled': 'Pedido cancelado correctamente.',
    'your order has been canceled': 'Pedido cancelado correctamente.',
    'order cancelled successfully': 'Pedido cancelado correctamente.',
    'order canceled successfully': 'Pedido cancelado correctamente.',
    'address saved successfully': 'Dirección guardada correctamente.',
    'profile updated successfully': 'Perfil actualizado correctamente.',
  };
  final translated = translations[key];
  if (translated != null) return translated;
  const fields = {
    'email': 'correo electrónico',
    'password': 'contraseña',
    'phone': 'teléfono',
    'name': 'nombre',
    'address': 'dirección',
    'otp': 'código de verificación',
    'country': 'país',
    'code': 'código',
    'message': 'mensaje',
  };
  final required = RegExp(r'^the ([\w ]+) field is required$').firstMatch(key);
  if (required != null) {
    final field = fields[required[1]];
    return field == null
        ? 'Completa los campos obligatorios.'
        : 'El campo $field es obligatorio.';
  }
  if (key.contains('email') &&
      (key.contains('valid') || key.contains('format'))) {
    return 'Ingresa un correo electrónico válido.';
  }
  if (key.contains('password') && key.contains('at least')) {
    final length = RegExp(r'at least (\d+)').firstMatch(key)?[1];
    return length == null
        ? 'Revisa los requisitos de la contraseña.'
        : 'La contraseña debe tener al menos $length caracteres.';
  }
  if (key.contains('socketexception') ||
      key.contains('clientexception') ||
      key.contains('network') ||
      key.contains('failed host lookup') ||
      key.contains('connection')) {
    return 'No pudimos conectar con el servidor. Revisa tu conexión.';
  }
  if (key.contains('timeout') || key.contains('timed out')) {
    return 'La solicitud tardó demasiado. Intenta nuevamente.';
  }
  if (RegExp(r'camera_access_denied|photo_access_denied|permission_denied')
      .hasMatch(key)) {
    return 'Revisa los permisos de la app en los ajustes del dispositivo.';
  }
  if (key.contains('successfully')) {
    return 'Operación completada correctamente.';
  }
  if (RegExp(
    r'\b(please|your|you|failed|invalid|required|unavailable|available|found|wrong|denied|unable|cannot|could|must|already|expired|rejected)\b',
  ).hasMatch(key)) {
    return fallback;
  }
  // Preserve Spanish messages, including messages with field names or brands.
  if (RegExp(
    r'[áéíóúñü¿¡]|\b(el|la|los|las|no|se|del|de|para|por|sin|tu|tus|una|un|ingresa|revisa|selecciona|completa|listo|correctamente|agregado|eliminado|registrado|vaciado|guardado|actualizado|cancelado|carrito|pedido|guardar|cancelar|volver|continuar|ver|cobertura|dirección|error al)\b',
    caseSensitive: false,
  ).hasMatch(message)) {
    return message;
  }
  return fallback;
}
