import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MyCustomSplashScreen extends StatefulWidget {
  final VoidCallback? onFinish;
  const MyCustomSplashScreen({super.key, this.onFinish});

  @override
  _MyCustomSplashScreenState createState() => _MyCustomSplashScreenState();
}

class _MyCustomSplashScreenState extends State<MyCustomSplashScreen>
    with TickerProviderStateMixin {
  // Animation constants
  static const _animationDuration = Duration(seconds: 3);
  static const _containerAnimationDuration = Duration(milliseconds: 2000);
  static const _textAnimationDuration = Duration(milliseconds: 1000);
  static const _navigationDelay = Duration(seconds: 4);

  // Initial values
  double _fontSize = 3;
  double _containerSize = 1.5;
  double _textOpacity = 0.0;
  double _containerOpacity = 0.0;

  late final AnimationController _controller;
  late final Animation<double> _textAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _scheduleNavigationAndAnimations();
  }

  void _initializeAnimations() {
    _controller = AnimationController(
      vsync: this,
      duration: _animationDuration,
    );

    _textAnimation = Tween<double>(begin: 40, end: 20).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.fastLinearToSlowEaseIn,
      ),
    )..addListener(_onTextAnimationChange);

    _controller.forward();
  }

  void _onTextAnimationChange() {
    if (context.mounted) {
      setState(() => _textOpacity = 1.0);
    }
  }

  void _scheduleNavigationAndAnimations() {
    Timer(const Duration(seconds: 2), _updateFontSize);
    Timer(const Duration(seconds: 2), _updateContainer);
    Timer(_navigationDelay, _navigateToMain);
  }

  void _updateFontSize() {
    if (context.mounted) setState(() => _fontSize = 1.06);
  }

  void _updateContainer() {
    if (context.mounted) {
      setState(() {
        _containerSize = 2;
        _containerOpacity = 1;
      });
    }
  }

  void _navigateToMain() {
    if (context.mounted) {
      if (widget.onFinish != null) {
        widget.onFinish!();
      } else {
        context.go('/NaviBar');
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Stack(
        children: [
          _buildAnimatedText(size),
          _buildAnimatedLogo(size),
        ],
      ),
    );
  }

  Widget _buildAnimatedText(Size size) {
    return Column(
      children: [
        AnimatedContainer(
          duration: _containerAnimationDuration,
          curve: Curves.fastLinearToSlowEaseIn,
          height: size.height / _fontSize,
        ),
        AnimatedOpacity(
          duration: _textAnimationDuration,
          opacity: _textOpacity,
          child: Text(
            'Agora',
            style: TextStyle(
              color: Colors.white,
              fontSize: _textAnimation.value,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedLogo(Size size) {
    return Center(
      child: AnimatedOpacity(
        duration: _containerAnimationDuration,
        curve: Curves.fastLinearToSlowEaseIn,
        opacity: _containerOpacity,
        child: AnimatedContainer(
          duration: _containerAnimationDuration,
          curve: Curves.fastLinearToSlowEaseIn,
          height: size.width / _containerSize,
          width: size.width / _containerSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
          ),
          child: Image.asset(
            'assets/agora.png',
            height: 120,
            width: 120,
          ),
        ),
      ),
    );
  }
}
