import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formato.dart';
import '../../datos/modelos/modelos.dart';
import '../../estado/providers.dart';
import '../cliente/mis_pedidos_pantalla.dart';
import '../../l10n/app_localizations.dart';
import '../comun/etiquetas.dart';
import '../comun/widgets.dart';

/// Qué pedidos se ven en el panel.
///
/// Vive aquí y no en los modelos porque no es parte del negocio: es cómo mira
/// el tendero su propia lista. *Pendientes* son los que le faltan atender, no
/// solo los que están en estado `pendiente`: un pedido ya confirmado sigue
/// siendo trabajo suyo hasta que lo entrega.
enum FiltroPedidos { todos, pendientes, anulados }

extension _FiltroPedidosX on FiltroPedidos {
  String texto(L l) => switch (this) {
        FiltroPedidos.todos => l.pedidosTodos,
        FiltroPedidos.pendientes => l.pedidosPendientes,
        FiltroPedidos.anulados => l.pedidosAnulados,
      };

  bool acepta(Pedido p) => switch (this) {
        FiltroPedidos.todos => true,
        FiltroPedidos.pendientes => p.estado.abierto,
        FiltroPedidos.anulados => p.estado == EstadoPedido.cancelado,
      };

  String vacio(L l) => switch (this) {
        FiltroPedidos.todos => l.sinPedidosAun,
        FiltroPedidos.pendientes => l.sinPedidosPendientes,
        FiltroPedidos.anulados => l.sinPedidosAnulados,
      };
}

class PedidosAdminPantalla extends ConsumerStatefulWidget {
  const PedidosAdminPantalla({super.key});

  @override
  ConsumerState<PedidosAdminPantalla> createState() =>
      _PedidosAdminPantallaState();
}

class _PedidosAdminPantallaState extends ConsumerState<PedidosAdminPantalla> {
  FiltroPedidos _filtro = FiltroPedidos.pendientes;

  Future<void> _accion(Future<void> Function() f) async {
    try {
      await f();
      if (mounted) refrescarTodo(ref);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final pedidos = ref.watch(pedidosTiendaProvider);
    final repo = ref.read(pedidosRepoProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navPedidos),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SegmentedButton<FiltroPedidos>(
              segments: [
                for (final f in FiltroPedidos.values)
                  ButtonSegment(value: f, label: Text(f.texto(l))),
              ],
              selected: {_filtro},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _filtro = s.first),
            ),
          ),
        ),
      ),
      body: AsyncVista(
        valor: pedidos,
        alReintentar: () => ref.invalidate(pedidosTiendaProvider),
        constructor: (todos) {
          final lista = ordenarParaTendero(
            todos.where(_filtro.acepta).toList(),
            DateTime.now(),
          );
          if (lista.isEmpty) {
            return EstadoVacio(
              icono: Icons.inbox_outlined,
              titulo: _filtro.vacio(l),
              // Un pedido anulado no va a entrar solo: ahí el consejo sobra.
              detalle: _filtro == FiltroPedidos.anulados
                  ? ''
                  : l.sinPedidosAunDetalle,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: lista.length,
            itemBuilder: (_, i) {
              final p = lista[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TarjetaPedido(
                  pedido: p,
                  mostrarCliente: true,
                  acciones: _Acciones(
                    pedido: p,
                    alAvanzar: () => _accion(
                      () => repo.cambiarEstado(p.id, p.estado.siguiente!),
                    ),
                    alCancelar: () => _accion(
                      () => repo.cambiarEstado(p.id, EstadoPedido.cancelado),
                    ),
                    alConfirmarPago: () => _accion(
                      () => repo.cambiarEstadoPago(p.id, EstadoPago.pagado),
                    ),
                    alRechazarPago: () => _accion(
                      () => repo.cambiarEstadoPago(p.id, EstadoPago.fallido),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _Acciones extends StatelessWidget {
  const _Acciones({
    required this.pedido,
    required this.alAvanzar,
    required this.alCancelar,
    required this.alConfirmarPago,
    required this.alRechazarPago,
  });

  final Pedido pedido;
  final VoidCallback alAvanzar;
  final VoidCallback alCancelar;
  final VoidCallback alConfirmarPago;
  final VoidCallback alRechazarPago;

  @override
  Widget build(BuildContext context) {
    final siguiente = pedido.estado.siguiente;
    final porVerificar = pedido.estadoPago == EstadoPago.verificando;
    final ahora = DateTime.now();
    final atrasado = pedido.pagoAtrasado(ahora);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (porVerificar) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L.of(context).verificaPago(
                    Formato.soles(pedido.total),
                    pedido.metodoPago.texto(L.of(context)),
                    pedido.referenciaPago.isEmpty
                        ? ''
                        : L.of(context)
                            .operacionSufijo(pedido.referenciaPago),
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onTertiaryContainer,
                  ),
                ),
                if (atrasado) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.schedule,
                          size: 16, color: Theme.of(context).colorScheme.error),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          L.of(context).pagoAtrasado(
                              ahora.difference(pedido.creadoEn).inHours),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: alConfirmarPago,
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(36)),
                        child: Text(L.of(context).pagoRecibido),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: alRechazarPago,
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(36)),
                        child: Text(L.of(context).pagoNoLlego),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            if (siguiente != null)
              Expanded(
                child: FilledButton(
                  onPressed: alAvanzar,
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(40)),
                  child: Text(L.of(context)
                      .marcarComo(siguiente.texto(L.of(context)).toLowerCase())),
                ),
              ),
            if (siguiente != null && pedido.estado.abierto)
              const SizedBox(width: 8),
            if (pedido.estado.abierto)
              OutlinedButton(
                onPressed: alCancelar,
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40)),
                child: Text(L.of(context).cancelar),
              ),
          ],
        ),
      ],
    );
  }
}
