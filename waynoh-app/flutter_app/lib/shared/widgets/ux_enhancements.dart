// lib/shared/widgets/ux_enhancements.dart
// UX Enhancement Layer — drop-in wrapper widgets (no core restructuring)

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'skeletons.dart';

// ═══════════════════════════════════════════════════════════════════════
// 1. DEBOUNCED BUTTON — prevents duplicate taps
// ═══════════════════════════════════════════════════════════════════════

/// Wraps any async onPressed callback, auto-disabling the button
/// for [cooldownMs] after the first tap. Preserves existing idempotencyKey logic.
class DebouncedButton extends StatefulWidget {
  final Widget child;
  final Future<void> Function()? onPressed;
  final int cooldownMs;

  const DebouncedButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.cooldownMs = 1500,
  });

  @override
  State<DebouncedButton> createState() => _DebouncedButtonState();
}

class _DebouncedButtonState extends State<DebouncedButton> {
  bool _isLocked = false;

  Future<void> _handleTap() async {
    if (_isLocked || widget.onPressed == null) return;
    setState(() => _isLocked = true);

    try {
      await widget.onPressed!();
    } finally {
      // Unlock after cooldown even if the callback throws
      Future.delayed(Duration(milliseconds: widget.cooldownMs), () {
        if (mounted) setState(() => _isLocked = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: _isLocked,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: _isLocked ? 0.6 : 1.0,
        child: GestureDetector(
          onTap: _handleTap,
          child: widget.child,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 2. SHIMMER IMAGE PLACEHOLDER — replaces CircularProgressIndicator
// ═══════════════════════════════════════════════════════════════════════

/// Drop-in replacement for the spinner used inside CachedNetworkImage.placeholder.
/// Shows a shimmer SkeletonBox that matches the image container size.
class ShimmerImagePlaceholder extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;

  const ShimmerImagePlaceholder({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 0,
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFE8EDF2),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 3. PRODUCT DETAIL SKELETON — full-page shimmer for product detail
// ═══════════════════════════════════════════════════════════════════════

/// Replaces the bare CircularProgressIndicator loading state on the
/// product detail screen with a content-shaped shimmer skeleton.
class ProductDetailSkeleton extends StatelessWidget {
  const ProductDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ShimmerLoading(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button placeholder
              const Padding(
                padding: EdgeInsets.all(12),
                child: SkeletonBox(width: 40, height: 40, borderRadius: 20),
              ),
              // Image placeholder
              Container(
                width: double.infinity,
                height: MediaQuery.of(context).size.height * 0.42,
                color: const Color(0xFFF0F2F5),
              ),
              const SizedBox(height: 20),
              // Title
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: SkeletonBox(
                    width: double.infinity, height: 22, borderRadius: 6),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: SkeletonBox(width: 180, height: 18, borderRadius: 6),
              ),
              const SizedBox(height: 20),
              // Price row
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    SkeletonBox(width: 100, height: 28, borderRadius: 6),
                    SizedBox(width: 12),
                    SkeletonBox(width: 60, height: 16, borderRadius: 4),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Description lines
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(
                        width: double.infinity, height: 14, borderRadius: 4),
                    SizedBox(height: 8),
                    SkeletonBox(
                        width: double.infinity, height: 14, borderRadius: 4),
                    SizedBox(height: 8),
                    SkeletonBox(width: 220, height: 14, borderRadius: 4),
                  ],
                ),
              ),
              const Spacer(),
              // Bottom CTA skeleton
              const Padding(
                padding: EdgeInsets.all(20),
                child: SkeletonBox(
                    width: double.infinity, height: 56, borderRadius: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 4. ISOLATE IMAGE PROCESSOR — offload heavy work from main thread
// ═══════════════════════════════════════════════════════════════════════

/// Top-level function (required by compute) — runs in a background isolate.
Future<Uint8List> _readFileBytes(String path) async {
  return await File(path).readAsBytes();
}

/// Reads file bytes on a background isolate via [compute] to prevent jank.
/// Usage: `final bytes = await IsolateImageProcessor.readBytes(xFile.path);`
class IsolateImageProcessor {
  /// Read bytes from a file path on a background isolate.
  /// Use this instead of `XFile.readAsBytes()` on the main thread.
  static Future<Uint8List> readBytes(String filePath) {
    return compute(_readFileBytes, filePath);
  }
}
