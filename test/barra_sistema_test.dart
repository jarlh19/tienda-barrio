import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tienda_barrio/datos/modelos/modelos.dart';
import 'package:tienda_barrio/estado/carrito.dart';
import 'package:tienda_barrio/ui/cliente/checkout_pantalla.dart';
import 'package:tienda_barrio/ui/tendero/tienda_pantalla.dart';

import 'ayuda.dart';

/// Desde Android 15 la app se dibuja de borde a borde: la barra de navegación
/// del sistema se superpone al contenido en vez de empujarlo. Si una pantalla
/// no reserva ese alto, su último control queda medio tapado y no se puede
/// tocar. Pasó con el botón de confirmar el pedido en un Moto con Android 16.
///
/// El alto de esa barra cambia entre modelos y entre usar los tres botones o
/// los gestos, así que no vale descontar un número fijo: hay que preguntarlo.

/// Alto parecido al de la barra de tres botones de un Android actual.
const _barra = 48.0;

/// Comprueba que [control] entre entero por encima de la barra del sistema.
void esperarSobreLaBarra(WidgetTester tester, Finder control) {
  final caja = tester.getRect(control);
  final alto = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final limite = alto - _barra;
  expect(
    caja.bottom <= limite,
    isTrue,
    reason: 'el control termina en ${caja.bottom} y la barra del sistema '
        'empieza en $limite: queda tapado',
  );
}

void main() {
  const agua = Producto(
    id: 'p2',
    nombre: 'San Luis Agua sin gas 625 ml',
    precio: 1.80,
    stock: 10,
    unidad: 'botella',
  );

  testWidgets('el botón de confirmar el pedido no queda bajo la barra',
      (tester) async {
    final alcance = ProviderContainer();
    addTearDown(alcance.dispose);
    alcance.read(carritoProvider.notifier).agregar(agua);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: alcance,
        child: pantalla(const CheckoutPantalla(), barraSistema: _barra),
      ),
    );
    await tester.pumpAndSettle();

    // Se baja del todo, que es donde el vecino encuentra el botón.
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();

    esperarSobreLaBarra(tester, find.textContaining('Confirmar pedido'));
  });

  testWidgets('el botón de guardar los números tampoco', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: pantalla(const TiendaPantalla(), barraSistema: _barra),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();

    esperarSobreLaBarra(tester, find.textContaining('Guardar números'));
  });
}
