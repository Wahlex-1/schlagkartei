import 'package:flutter/material.dart';

/// Something wider than the page. While there is more to the right it says so and
/// fades out there, so that a table never just looks cut off (ADR-119).
class SidewaysScroll extends StatefulWidget {
  const SidewaysScroll({required this.child, required this.hint, super.key});

  final Widget child;
  final String hint;

  @override
  State<SidewaysScroll> createState() => _SidewaysScrollState();
}

class _SidewaysScrollState extends State<SidewaysScroll> {
  final _controller = ScrollController();
  var _wider = false;
  var _more = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _measure(ScrollMetrics m) {
    final wider = m.maxScrollExtent > 1;
    final more = m.extentAfter > 1;
    if (wider != _wider || more != _more) {
      setState(() {
        _wider = wider;
        _more = more;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) {
          _measure(n.metrics);
          return false;
        },
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            _measure(n.metrics);
            return false;
          },
          child: Scrollbar(
            controller: _controller,
            thumbVisibility: true,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => LinearGradient(
                stops: const [0.88, 1],
                colors: [Colors.black, _more ? Colors.transparent : Colors.black],
              ).createShader(bounds),
              child: SingleChildScrollView(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: 10),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
      if (_wider)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Text(
            widget.hint,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.end,
          ),
        ),
    ],
  );
}
