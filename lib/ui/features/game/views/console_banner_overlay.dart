import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../domain/models/trade_and_auction_models.dart';
import '../../../core/app_theme.dart';

class ConsoleBannerOverlay extends StatefulWidget {
  const ConsoleBannerOverlay({
    super.key,
    required this.banner,
  });

  final ConsoleBannerEvent? banner;

  @override
  State<ConsoleBannerOverlay> createState() => _ConsoleBannerOverlayState();
}

class _ConsoleBannerOverlayState extends State<ConsoleBannerOverlay> {
  ConsoleBannerEvent? _displayed;
  bool _visible = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    if (widget.banner != null) {
      _trigger(widget.banner!);
    }
  }

  @override
  void didUpdateWidget(covariant ConsoleBannerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.banner;
    if (next != null && next.seq != oldWidget.banner?.seq) {
      _trigger(next);
    }
  }

  void _trigger(ConsoleBannerEvent event) {
    _hideTimer?.cancel();
    setState(() {
      _displayed = event;
      _visible = true;
    });
    _hideTimer = Timer(const Duration(milliseconds: 2450), () {
      if (mounted) {
        setState(() => _visible = false);
      }
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = _displayed;
    if (event == null) return const SizedBox.shrink();
    final accent = event.tone.color;

    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: AnimatedSlide(
            offset: _visible ? Offset.zero : const Offset(0, -0.35),
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutBack,
            child: AnimatedOpacity(
              opacity: _visible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 220),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[Color(0xF50F172A), Color(0xF2172A46)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: accent, width: 2),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: accent.withValues(alpha: 0.28),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Icon(event.tone.icon, color: accent, size: 21),
                      ),
                      const SizedBox(width: 11),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                event.tag,
                                style: const TextStyle(
                                  color: Color(0xFF06131F),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.9,
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              event.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.ivory,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              event.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.mutedText,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
