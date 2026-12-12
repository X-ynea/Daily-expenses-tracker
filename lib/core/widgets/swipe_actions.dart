import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

/// Une action révélée en glissant une ligne vers la gauche.
class SwipeAction {
  const SwipeAction({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
}

/// Glisser vers la gauche révèle des boutons (ex. Supprimer).
/// Une seule ligne reste ouverte à la fois ; toucher la ligne la referme.
/// Les actions sont aussi proposées aux lecteurs d'écran, qui ne glissent pas.
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    super.key,
    required this.child,
    required this.actions,
    this.actionWidth = 76,
    this.borderRadius = 22,
    this.onTap,
  });

  final Widget child;

  /// Toucher la ligne fermée (une ligne ouverte se referme simplement).
  final VoidCallback? onTap;
  final List<SwipeAction> actions;
  final double actionWidth;
  final double borderRadius;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions>
    with SingleTickerProviderStateMixin {
  static _SwipeActionsState? _open;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  double get _maxOffset => widget.actionWidth * widget.actions.length;

  @override
  void dispose() {
    if (_open == this) _open = null;
    _controller.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails _) {
    if (_open != null && _open != this) _open!.close();
    _controller.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _controller.value -= details.primaryDelta! / _maxOffset;
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final shouldOpen =
        velocity < -300 || (velocity <= 300 && _controller.value > 0.5);
    shouldOpen ? open() : close();
  }

  void open() {
    _open = this;
    _controller.animateTo(1, curve: Curves.easeOutCubic);
  }

  void close() {
    if (_open == this) _open = null;
    _controller.animateTo(0, curve: Curves.easeOutCubic);
  }

  void _run(SwipeAction action) {
    close();
    action.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    return Semantics(
      customSemanticsActions: {
        for (final a in widget.actions)
          CustomSemanticsAction(label: a.label): () => a.onTap(),
      },
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // Les boutons occupent aussi, sous la ligne, la largeur de son
            // arrondi : une fois ouverte, ses coins droits ne laissent pas
            // voir le fond de l'écran.
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: _maxOffset + widget.borderRadius,
              child: Row(
                children: [
                  for (final (i, a) in widget.actions.indexed)
                    SizedBox(
                      width:
                          widget.actionWidth +
                          (i == 0 ? widget.borderRadius : 0),
                      child: Material(
                        color: a.background,
                        child: InkWell(
                          onTap: () => _run(a),
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: i == 0 ? widget.borderRadius : 0,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(a.icon, color: a.foreground, size: 20),
                                const SizedBox(height: 4),
                                Text(
                                  a.label,
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    fontVariations: const [
                                      FontVariation.weight(800),
                                    ],
                                    color: a.foreground,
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
            // La translation englobe la zone tactile : une fois la ligne
            // glissée, les boutons révélés reçoivent bien les touchers.
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => Transform.translate(
                offset: Offset(-_controller.value * _maxOffset, 0),
                child: child,
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                onTap: () {
                  if (_controller.value > 0) {
                    close();
                  } else {
                    widget.onTap?.call();
                  }
                },
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
