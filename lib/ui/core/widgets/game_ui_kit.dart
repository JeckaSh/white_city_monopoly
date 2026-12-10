import 'package:flutter/material.dart';

import '../app_theme.dart';

enum GameButtonVariant {
  primary,
  emerald,
  amber,
  secondary,
  danger,
}

/// Layered frosted-navy surface panel with subtle gradient and luminous border.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 22,
    this.accentColor,
    this.highlighted = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? accentColor;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final borderAccent = accentColor ?? AppTheme.goldLight;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highlighted
              ? <Color>[
                  const Color(0xFF193258),
                  const Color(0xFF11223D),
                ]
              : <Color>[
                  const Color(0xF215243D),
                  const Color(0xF50E192B),
                ],
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderAccent.withValues(alpha: highlighted ? 0.55 : 0.24),
          width: highlighted ? 1.5 : 1.1,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          if (highlighted)
            BoxShadow(
              color: borderAccent.withValues(alpha: 0.14),
              blurRadius: 18,
              spreadRadius: 1,
            ),
        ],
      ),
      child: child,
    );
  }
}

/// Tactile console-inspired button built on [ButtonStyleButton] for full
/// accessibility, keyboard focus, ripple feedback, and widget-test compatibility.
class GameActionButton extends StatelessWidget {
  const GameActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = GameButtonVariant.primary,
    this.badgeText,
    this.compact = false,
    this.expand = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GameButtonVariant variant;
  final String? badgeText;
  final bool compact;
  final bool expand;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = compact ? 13.0 : 16.0;
    final verticalPad = compact ? 10.0 : 13.5;
    final horizontalPad = compact ? 12.0 : 18.0;

    final (
      Color bg,
      Color fg,
      Color rim,
      bool isFilled,
    ) = switch (variant) {
      GameButtonVariant.primary => (
          AppTheme.gold,
          const Color(0xFF041322),
          const Color(0xFF0284C7),
          true,
        ),
      GameButtonVariant.emerald => (
          AppTheme.emeraldLight,
          const Color(0xFF031C14),
          const Color(0xFF059669),
          true,
        ),
      GameButtonVariant.amber => (
          AppTheme.amberLight,
          const Color(0xFF1F1100),
          const Color(0xFFD97706),
          true,
        ),
      GameButtonVariant.secondary => (
          AppTheme.surfaceElevated,
          AppTheme.ivory,
          AppTheme.gold,
          false,
        ),
      GameButtonVariant.danger => (
          const Color(0x29EF4444),
          const Color(0xFFFCA5A5),
          AppTheme.danger,
          false,
        ),
    };

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: compact ? 17.5 : 20),
          SizedBox(width: compact ? 6 : 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: isFilled ? FontWeight.w900 : FontWeight.w800,
              fontSize: compact ? 13 : 14.8,
              letterSpacing: 0.15,
            ),
          ),
        ),
        if (badgeText != null) ...<Widget>[
          const SizedBox(width: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 1.5),
            decoration: BoxDecoration(
              color: isFilled
                  ? Colors.black.withValues(alpha: 0.18)
                  : rim.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              badgeText!,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: isFilled ? fg : AppTheme.goldLight,
              ),
            ),
          ),
        ],
      ],
    );

    Widget button;
    if (isFilled) {
      button = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: enabled
              ? <BoxShadow>[
                  BoxShadow(
                    color: rim.withValues(alpha: 0.75),
                    offset: const Offset(0, 3),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: bg.withValues(alpha: 0.25),
                    offset: const Offset(0, 6),
                    blurRadius: 14,
                  ),
                ]
              : const <BoxShadow>[],
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledBackgroundColor: const Color(0xFF1A273D),
            disabledForegroundColor: const Color(0xFF64748B),
            elevation: 0,
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: verticalPad,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
          child: content,
        ),
      );
    } else {
      button = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: enabled
              ? <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    offset: const Offset(0, 2.5),
                    blurRadius: 6,
                  ),
                ]
              : const <BoxShadow>[],
        ),
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledBackgroundColor: const Color(0x66101B2E),
            disabledForegroundColor: const Color(0xFF475569),
            side: BorderSide(
              color: enabled
                  ? rim.withValues(alpha: 0.48)
                  : Colors.white.withValues(alpha: 0.08),
              width: 1.35,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: verticalPad,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
          child: content,
        ),
      );
    }

    if (tooltip != null && tooltip!.isNotEmpty) {
      button = Tooltip(message: tooltip!, child: button);
    }
    if (expand) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}

/// Wide console-style card button used for Main Menu game modes.
/// Built directly on [FilledButton] / [OutlinedButton] ([ButtonStyleButton]).
class MenuModeCardButton extends StatelessWidget {
  const MenuModeCardButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onPressed,
    this.accentColor = AppTheme.gold,
    this.badgeText,
    this.isPrimaryHero = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color accentColor;
  final String? badgeText;
  final bool isPrimaryHero;

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isPrimaryHero
                    ? <Color>[
                        const Color(0x26041322),
                        const Color(0x14041322),
                      ]
                    : <Color>[
                        accentColor.withValues(alpha: 0.24),
                        accentColor.withValues(alpha: 0.10),
                      ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isPrimaryHero
                    ? const Color(0x33041322)
                    : accentColor.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(
              icon,
              size: 25,
              color: isPrimaryHero ? const Color(0xFF041322) : accentColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: isPrimaryHero
                              ? const Color(0xFF041322)
                              : AppTheme.ivory,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    if (badgeText != null) ...<Widget>[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isPrimaryHero
                              ? const Color(0x29041322)
                              : accentColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeText!,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                            color: isPrimaryHero
                                ? const Color(0xFF041322)
                                : accentColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.3,
                    height: 1.28,
                    fontWeight: FontWeight.w600,
                    color: isPrimaryHero
                        ? const Color(0xCC061C30)
                        : AppTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: isPrimaryHero
                  ? const Color(0x1F041322)
                  : Colors.white.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: isPrimaryHero ? const Color(0xFF041322) : accentColor,
            ),
          ),
        ],
      ),
    );

    if (isPrimaryHero) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: accentColor.withValues(alpha: 0.6),
              offset: const Offset(0, 3.5),
              blurRadius: 0,
            ),
            BoxShadow(
              color: accentColor.withValues(alpha: 0.25),
              offset: const Offset(0, 8),
              blurRadius: 20,
            ),
          ],
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: accentColor,
            foregroundColor: const Color(0xFF041322),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          child: child,
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            offset: const Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: const Color(0xEB15243D),
          foregroundColor: AppTheme.ivory,
          side: BorderSide(
            color: accentColor.withValues(alpha: 0.42),
            width: 1.4,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Standardized top navigation bar for sub-screens (Single Player, Multiplayer, Settings).
class SubScreenHeaderBar extends StatelessWidget {
  const SubScreenHeaderBar({
    super.key,
    required this.backLabel,
    required this.onBack,
    this.trailing,
  });

  final String backLabel;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        OutlinedButton.icon(
          onPressed: onBack,
          style: OutlinedButton.styleFrom(
            backgroundColor: AppTheme.surfaceElevated.withValues(alpha: 0.85),
            foregroundColor: AppTheme.ivory,
            side: const BorderSide(color: AppTheme.subtleBorder),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: Text(
            backLabel,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 10),
        if (trailing != null) Expanded(child: Align(
          alignment: Alignment.centerRight,
          child: trailing!,
        )),
      ],
    );
  }
}
