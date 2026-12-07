import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/app_scope.dart';
import '../../controllers/navigation_controller.dart';
import '../../models/delivery_order.dart';
import '../../models/json.dart';
import '../../models/vehicle.dart';
import 'route_map.dart';
import 'ui.dart';

class DeliveryNavigationScope extends InheritedWidget {
  const DeliveryNavigationScope({
    super.key,
    required this.navigation,
    required super.child,
  });
  final DeliveryNavigationController navigation;
  static DeliveryNavigationController of(BuildContext context) => context
      .getInheritedWidgetOfExactType<DeliveryNavigationScope>()!
      .navigation;
  @override
  bool updateShouldNotify(DeliveryNavigationScope oldWidget) =>
      navigation != oldWidget.navigation;
}

class DeliveryMapLayout extends StatefulWidget {
  const DeliveryMapLayout({
    super.key,
    required this.order,
    required this.informationBuilder,
    this.autoNavigate = false,
  });
  final DeliveryOrder order;
  final List<Widget> Function(BuildContext) informationBuilder;
  final bool autoNavigate;
  @override
  State<DeliveryMapLayout> createState() => _DeliveryMapLayoutState();
}

class _DeliveryMapLayoutState extends State<DeliveryMapLayout>
    with WidgetsBindingObserver {
  late final DeliveryNavigationController navigation;
  final sheet = DraggableScrollableController();
  double extent = .28;
  bool _landscapePanelOpen = true;
  @override
  void initState() {
    super.initState();
    navigation = DeliveryNavigationController(AppScope.read(context));
    WidgetsBinding.instance.addObserver(this);
    _updateOrder();
  }

  void _updateOrder() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) {
      navigation.updateOrder(widget.order, autoStart: widget.autoNavigate);
    }
  });
  @override
  void didUpdateWidget(DeliveryMapLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateOrder();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      navigation.setForeground(state == AppLifecycleState.resumed);
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    navigation.dispose();
    sheet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DeliveryNavigationScope(
    navigation: navigation,
    child: Builder(
      builder: (context) => LayoutBuilder(
        builder: (context, constraints) {
          final isLandscape =
              MediaQuery.orientationOf(context) == Orientation.landscape ||
              (constraints.maxWidth > constraints.maxHeight &&
                  constraints.maxWidth >= 480);
          final vehicle = RiderVehicle.from(
            AppScope.of(context).user['v_type'],
          );
          if (isLandscape) {
            final panelWidth = (constraints.maxWidth * 0.40).clamp(
              280.0,
              380.0,
            );
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: navigation,
                          builder: (_, _) => RouteMap(
                            widget.order,
                            height: constraints.maxHeight,
                            navigation: navigation,
                            fullScreen: true,
                            bottomInset: _landscapePanelOpen ? 0 : 64,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 12,
                        right: 160,
                        child: AnimatedBuilder(
                          animation: navigation,
                          builder: (context, _) {
                            if (!navigation.active) {
                              return const SizedBox.shrink();
                            }
                            return Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              elevation: 2,
                              shadowColor: Colors.black12,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.turn_right_rounded,
                                      color: primary,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            navigation.loading
                                                ? 'Calculando recorrido…'
                                                : navigation.error != null
                                                ? 'Recorrido no disponible'
                                                : navigation.instruction,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: dark,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if (navigation.route != null)
                                            Text(
                                              '${navigation.route!.distanceLabel} · ${navigation.route!.durationLabel}',
                                              style: const TextStyle(
                                                color: muted,
                                                fontSize: 11,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Cerrar navegación',
                                      onPressed: navigation.stop,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 12,
                        child: ActionChip(
                          avatar: Icon(
                            _landscapePanelOpen
                                ? Icons.fullscreen_rounded
                                : Icons.receipt_long_outlined,
                            size: 16,
                            color: dark,
                          ),
                          label: Text(
                            _landscapePanelOpen
                                ? 'Ver todo el mapa'
                                : 'Ver detalles',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: dark,
                            ),
                          ),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFDCE2DA)),
                          onPressed: () => setState(
                            () => _landscapePanelOpen = !_landscapePanelOpen,
                          ),
                        ),
                      ),
                      if (!_landscapePanelOpen)
                        Positioned(
                          bottom: 12,
                          left: 14,
                          right: 14,
                          child: Material(
                            color: Colors.white,
                            elevation: 4,
                            shadowColor: const Color(0x3303451F),
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () =>
                                  setState(() => _landscapePanelOpen = true),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: soft,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        navigation.target ==
                                                NavigationTarget.pickup
                                            ? Icons.storefront_outlined
                                            : Icons.location_on_outlined,
                                        color: primary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            navigation.target ==
                                                    NavigationTarget.pickup
                                                ? 'Recojo · ${widget.order.storeName}'
                                                : 'Entrega · ${string(widget.order.customer['name'], 'Cliente')}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: dark,
                                            ),
                                          ),
                                          Text(
                                            navigation.target ==
                                                    NavigationTarget.pickup
                                                ? string(
                                                    widget
                                                        .order
                                                        .store['address'],
                                                  )
                                                : string(
                                                    widget
                                                        .order
                                                        .customer['address'],
                                                  ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (navigation.route != null) ...[
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            navigation.route!.durationLabel,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: primary,
                                            ),
                                          ),
                                          Text(
                                            navigation.route!.distanceLabel,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    FilledButton.icon(
                                      onPressed: navigation.loading
                                          ? null
                                          : navigation.start,
                                      icon: const Icon(
                                        Icons.navigation_rounded,
                                        size: 15,
                                      ),
                                      label: Text(
                                        navigation.active
                                            ? 'Recalcular'
                                            : 'Navegar',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 36),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    IconButton.filledTonal(
                                      tooltip: 'Ver detalles de entrega',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.receipt_long_outlined,
                                        size: 18,
                                      ),
                                      style: IconButton.styleFrom(
                                        backgroundColor: soft,
                                        foregroundColor: dark,
                                      ),
                                      onPressed: () => setState(
                                        () => _landscapePanelOpen = true,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_landscapePanelOpen)
                  Container(
                    width: panelWidth,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        left: BorderSide(color: Color(0xFFE2EAD8), width: 1),
                      ),
                    ),
                    child: ListView(
                      key: const Key('delivery-information-scroll'),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      children: _buildDeliveryInformationList(
                        context,
                        vehicle,
                        isLandscape: true,
                        onToggleMap: () =>
                            setState(() => _landscapePanelOpen = false),
                      ),
                    ),
                  ),
              ],
            );
          }

          return Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: navigation,
                  builder: (_, _) => RouteMap(
                    widget.order,
                    height: constraints.maxHeight,
                    navigation: navigation,
                    fullScreen: true,
                    bottomInset: constraints.maxHeight * extent.clamp(.18, .92),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: AnimatedBuilder(
                  animation: navigation,
                  builder: (context, _) {
                    if (!navigation.active || extent > .72) {
                      return const SizedBox.shrink();
                    }
                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      elevation: 0,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.turn_right_rounded,
                              color: primary,
                              size: 29,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    navigation.loading
                                        ? 'Calculando recorrido…'
                                        : navigation.error != null
                                        ? 'Recorrido no disponible'
                                        : navigation.instruction,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: dark,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (navigation.route != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 5),
                                      child: Text(
                                        '${navigation.route!.distanceLabel} · ${navigation.route!.durationLabel}',
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Cerrar navegación',
                              onPressed: navigation.stop,
                              icon: const Icon(Icons.close_rounded, size: 20),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              NotificationListener<DraggableScrollableNotification>(
                onNotification: (notification) {
                  if ((notification.extent - extent).abs() > .025 ||
                      notification.extent == notification.minExtent ||
                      notification.extent == notification.maxExtent) {
                    setState(() => extent = notification.extent);
                  }
                  return false;
                },
                child: DraggableScrollableSheet(
                  key: const Key('delivery-information-sheet'),
                  controller: sheet,
                  initialChildSize: .28,
                  minChildSize: .18,
                  maxChildSize: .92,
                  snap: true,
                  snapSizes: const [.28, .55, .92],
                  builder: (context, scrollController) => Material(
                    color: Colors.white,
                    elevation: 8,
                    shadowColor: const Color(0x3303451F),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView(
                      key: const Key('delivery-information-scroll'),
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      children: _buildDeliveryInformationList(
                        context,
                        vehicle,
                        isLandscape: false,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  List<Widget> _buildDeliveryInformationList(
    BuildContext context,
    RiderVehicle vehicle, {
    required bool isLandscape,
    VoidCallback? onToggleMap,
  }) => [
    if (!isLandscape)
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => sheet.animateTo(
          extent < .5 ? .55 : .18,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        ),
        child: Padding(
          key: const Key('delivery-sheet-handle'),
          padding: const EdgeInsets.only(top: 12, bottom: 12),
          child: Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFCCD8CE),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ),
    Row(
      children: [
        Expanded(
          child: Text(
            'Datos de la entrega',
            style: TextStyle(
              fontSize: isLandscape ? 16 : 18,
              fontWeight: FontWeight.w800,
              color: dark,
            ),
          ),
        ),
        if (!isLandscape)
          IconButton(
            tooltip: extent < .5 ? 'Ver datos de la entrega' : 'Ver mapa',
            onPressed: () => sheet.animateTo(
              extent < .5 ? .92 : .28,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            ),
            icon: Icon(
              extent < .5 ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            ),
          )
        else ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
            decoration: BoxDecoration(
              color: soft,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '#${widget.order.id}',
              style: const TextStyle(
                color: primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (onToggleMap != null) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Ver todo el mapa',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.fullscreen_rounded, size: 22, color: dark),
              onPressed: onToggleMap,
            ),
          ],
        ],
      ],
    ),
    Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.order.status == 3
                    ? 'Ve al punto de recojo'
                    : widget.order.status == 4
                    ? 'Entrega en curso'
                    : widget.order.statusLabel,
                maxLines: 2,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: dark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.order.storeName} · #${widget.order.id}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 3),
              Text(
                vehicle.label,
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SvgPicture.asset(
          vehicle.asset,
          width: 76,
          height: 48,
          semanticsLabel: vehicle.label,
        ),
      ],
    ),
    const SizedBox(height: 12),
    AnimatedBuilder(
      animation: navigation,
      builder: (context, _) => Row(
        children: [
          Expanded(
            child: Text(
              navigation.targetLabel,
              style: const TextStyle(
                color: primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: navigation.loading ? null : navigation.start,
            icon: const Icon(Icons.navigation_rounded, size: 17),
            label: Text(navigation.active ? 'Recalcular' : 'Navegar'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 43),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
          ),
        ],
      ),
    ),
    const Divider(height: 28),
    AnimatedBuilder(
      animation: navigation,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (navigation.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                navigation.error!,
                style: const TextStyle(color: muted, fontSize: 12, height: 1.5),
              ),
            ),
          if (navigation.route != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: soft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 20,
                    runSpacing: 8,
                    children: [
                      Text(
                        navigation.route!.durationLabel,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                      Text(
                        navigation.route!.distanceLabel,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    navigation.targetLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: dark,
                    ),
                  ),
                  Text(
                    navigation.target == NavigationTarget.pickup
                        ? string(widget.order.store['address'])
                        : string(widget.order.customer['address']),
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tiempo estimado del recorrido',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            ),
            for (final warning in navigation.route!.warnings)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  warning,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Recojo'),
                selected: navigation.target == NavigationTarget.pickup,
                labelStyle: filterLabel(
                  navigation.target == NavigationTarget.pickup,
                ),
                onSelected: (_) => navigation.select(NavigationTarget.pickup),
              ),
              ChoiceChip(
                label: const Text('Entrega'),
                selected: navigation.target == NavigationTarget.delivery,
                labelStyle: filterLabel(
                  navigation.target == NavigationTarget.delivery,
                ),
                onSelected: (_) => navigation.select(NavigationTarget.delivery),
              ),
              ActionChip(
                label: const Text('Ver recorrido'),
                labelStyle: filterLabel(false),
                avatar: const Icon(Icons.route_outlined, size: 17),
                onPressed: navigation.overview,
              ),
            ],
          ),
        ],
      ),
    ),
    const SizedBox(height: 12),
    ...widget.informationBuilder(context),
  ];
}
