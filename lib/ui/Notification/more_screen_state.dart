import 'dart:async';

import 'package:flutter/material.dart';

/// Manages all state for the More screen including animations, subscriptions, and UI state
class MoreScreenState {
  // Animation controllers
  late AnimationController animationController;
  late AnimationController shimmerController;
  late Animation<double> fadeAnimation;
  late Animation<Offset> slideAnimation;

  // Live-update subscription state
  StreamSubscription? rankingSub;
  StreamSubscription? moversSub;
  String? subscribedCategory;
  bool showLiveUpdate = false;
  Timer? liveUpdateTimer;

  // Highlighting state
  Set<String> highlightedStoreIds = {};
  Timer? highlightTimer;
  Map<String, int> lastTopRanks = {};

  // Recent mover data
  final Map<String, Map<String, dynamic>> recentMoverData = {};
  Timer? recentMoverTimer;

  // Rank position tracking
  final Map<String, int> currentRankPositions = {};

  // Toast notifications
  bool showToast = false;
  String toastText = '';
  Timer? toastTimer;

  /// Initialize animations with provided vsync
  void initializeAnimations(TickerProvider vsync) {
    animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: vsync,
    );

    shimmerController = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: vsync,
    )..repeat();

    fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: animationController, curve: Curves.easeInOut),
    );

    slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: animationController, curve: Curves.easeOutCubic),
    );

    animationController.forward();
  }

  /// Dispose all resources
  void dispose() {
    animationController.dispose();
    shimmerController.dispose();
    rankingSub?.cancel();
    moversSub?.cancel();
    liveUpdateTimer?.cancel();
    highlightTimer?.cancel();
    recentMoverTimer?.cancel();
    toastTimer?.cancel();
  }

  /// Trigger live update indicator
  void triggerLiveIndicator(VoidCallback onUpdate) {
    showLiveUpdate = true;
    onUpdate();

    liveUpdateTimer?.cancel();
    liveUpdateTimer = Timer(const Duration(seconds: 2), () {
      showLiveUpdate = false;
      onUpdate();
    });
  }

  /// Show toast message
  void showToastMessage(String text, VoidCallback onUpdate,
      {int durationMs = 1600}) {
    toastTimer?.cancel();
    showToast = true;
    toastText = text;
    onUpdate();

    toastTimer = Timer(Duration(milliseconds: durationMs), () {
      showToast = false;
      onUpdate();
    });
  }

  /// Cancel all subscriptions
  void cancelSubscriptions() {
    rankingSub?.cancel();
    moversSub?.cancel();
    rankingSub = null;
    moversSub = null;
    subscribedCategory = null;
  }
}
