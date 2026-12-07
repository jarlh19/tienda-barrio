import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tienda_barrio/datos/modelos/modelos.dart';
import 'package:tienda_barrio/datos/repos/repos.dart';
import 'package:tienda_barrio/estado/providers.dart';
import 'package:tienda_barrio/ui/tendero/pedidos_admin_pantalla.dart';

import 'ayuda.dart';

/// El panel del tendero filtra entre todos, pendientes y anulados.
///
/// *Pendientes* son los que le faltan atender, no solo los que están en estado
/// `pendiente`: un pedido ya confirmado sigue siendo trabajo suyo. Lo que ya
/// entregó solo aparece en *Todos*.

Pedido _pedido(String id, String cliente, EstadoPedido estado) => Pedido(
      id: id,
      clienteId: 'c-$id',
      clienteNombre: cliente,
      items: const [
        ItemPedido(
          productoId: 'p1',
          nombre: 'Pan francés',
          precioUnitario: 0.25,
          cantidad: 4,
          unidad: 'und',
        ),
      ],
      creadoEn: DateTime(2026, 12, 7, 10),
      estado: estado,
    );

final _pedidos = [
  _pedido('1', 'Rosa', EstadoPedido.pendiente),
  _pedido('2', 'Luis', EstadoPedido.confirmado),
  _pedido('3', 'Elena', EstadoPedido.entregado),
  _pedido('4', 'Mario', EstadoPedido.cancelado),
];

class _PedidosFalsos implements PedidosRepo {
  @override
  Stream<List<Pedido>> flujoTodos() => Stream.value(_pedidos);

  @override
  Future<List<Pedido>> todos() async => _pedidos;

  // La pantalla solo lee; el resto del contrato no se usa en esta prueba.
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  Future<void> abrir(WidgetTester tester) async {
    // Un lienzo alto: ListView solo construye lo que se ve, y con el alto de
    // prueba por defecto el cuarto pedido no llegaría a existir.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 2000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [pedidosRepoProvider.overrideWithValue(_PedidosFalsos())],
        child: pantalla(const PedidosAdminPantalla()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('arranca en pendientes y deja fuera lo entregado y lo anulado',
      (tester) async {
    await abrir(tester);

    expect(find.text('Rosa'), findsOneWidget);
    expect(find.text('Luis'), findsOneWidget,
        reason: 'un pedido confirmado sigue estando por atender');
    expect(find.text('Elena'), findsNothing);
    expect(find.text('Mario'), findsNothing);
  });

  testWidgets('Todos los muestra los cuatro', (tester) async {
    await abrir(tester);

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();

    for (final nombre in ['Rosa', 'Luis', 'Elena', 'Mario']) {
      expect(find.text(nombre), findsOneWidget);
    }
  });

  testWidgets('Anulados deja solo el cancelado', (tester) async {
    await abrir(tester);

    await tester.tap(find.text('Anulados'));
    await tester.pumpAndSettle();

    expect(find.text('Mario'), findsOneWidget);
    expect(find.text('Rosa'), findsNothing);
    expect(find.text('Elena'), findsNothing);
  });
}
