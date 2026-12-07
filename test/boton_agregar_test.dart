import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tienda_barrio/ui/cliente/catalogo_pantalla.dart';

import 'ayuda.dart';

/// El botón de agregar lleva un "+" para que se reconozca sin leerlo, en una
/// grilla donde hay uno por producto. El riesgo de meter un ícono en una
/// tarjeta angosta es que el texto ya no entre: en un celular chico la tarjeta
/// mide poco más de 140 puntos de ancho.
void main() {
  Future<void> abrirCatalogo(WidgetTester tester, Size tamano) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = tamano;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(child: pantalla(const CatalogoPantalla())),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('el botón de agregar lleva el signo de más', (tester) async {
    await abrirCatalogo(tester, const Size(400, 800));

    expect(
      find.widgetWithIcon(FilledButton, Icons.add),
      findsWidgets,
      reason: 'cada producto disponible ofrece agregarlo con un +',
    );
    // El texto se queda: el ícono acompaña, no reemplaza.
    expect(find.text('Agregar'), findsWidgets);
  });

  testWidgets('en un celular angosto el texto no se desborda', (tester) async {
    // Un desbordamiento levanta una excepción y tumba la prueba sola.
    await abrirCatalogo(tester, const Size(320, 640));

    expect(find.text('Agregar'), findsWidgets);
  });
}
