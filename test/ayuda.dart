import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tienda_barrio/estado/preferencias.dart';
import 'package:tienda_barrio/l10n/app_localizations.dart';

/// Utilidades para las pruebas de interfaz.
///
/// Desde que la app sigue el idioma del celular, una prueba que busque texto
/// en español tiene que decir en qué idioma está mirando: el entorno de
/// pruebas arranca en inglés y, sin fijarlo, las búsquedas fallarían por un
/// motivo que no tiene nada que ver con lo que se está probando.

class _IdiomaFijo extends IdiomaNotifier {
  _IdiomaFijo(this._idioma);

  final Locale _idioma;

  @override
  Locale? build() => _idioma;
}

/// Overrides para que la app corra en [idioma].
List<Override> en(String idioma) =>
    [idiomaProvider.overrideWith(() => _IdiomaFijo(Locale(idioma)))];

/// Una pantalla suelta, con las traducciones cargadas.
///
/// [barraSistema] simula el alto de la barra de navegación de Android, la de
/// los tres botones o la del gesto. Vale cero en un test corriente; se le pone
/// un alto para comprobar que nada del contenido queda debajo de ella.
Widget pantalla(Widget hija, {String idioma = 'es', double barraSistema = 0}) =>
    MaterialApp(
      locale: Locale(idioma),
      supportedLocales: L.supportedLocales,
      localizationsDelegates: L.localizationsDelegates,
      builder: (context, hijo) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: EdgeInsets.only(bottom: barraSistema),
          viewPadding: EdgeInsets.only(bottom: barraSistema),
        ),
        child: hijo!,
      ),
      home: hija,
    );
