import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class JobyPixelBuddy extends StatefulWidget {
  final String? externalSpeech;
  final bool? externalFacingRight;
  final bool pauseRoam;
  final ValueChanged<Offset>? onPositionChanged;

  const JobyPixelBuddy({
    super.key,
    this.externalSpeech,
    this.externalFacingRight,
    this.pauseRoam = false,
    this.onPositionChanged,
  });

  @override
  State<JobyPixelBuddy> createState() => _JobyPixelBuddyState();
}

// Expression states
enum _BuddyExpression { idle, jumping, pleading, resigned, wheee }

// Movement types
enum _MoveType { cornerPeek, centerHop, crossDash, diagonalLeap }

class _JobyPixelBuddyState extends State<JobyPixelBuddy>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // Palette
  static const _darkNavy = Color(0xFF0A2540);
  static const _mediumBlue = Color(0xFF1565C0);
  static const _brightBlue = Color(0xFF1E88E5);
  static const _white = Color(0xFFFFFFFF);
  static const _lightCyan = Color(0xFF4FC3F7);
  static const _gold = Color(0xFFFFD54F);

  // Sizing
  double get _buddySize => 64.w;

  // Position & direction
  double _posX = 20;
  double _posY = 200;
  bool _facingRight = true;

  // Drag & fling physics state
  bool _isDragging = false;
  bool _isFlinging = false;
  double _vx = 0.0;
  double _vy = 0.0;
  double _dragTilt = 0.0;
  Ticker? _flingTicker;
  Duration _lastFlingElapsed = Duration.zero;

  // Expression
  _BuddyExpression _expression = _BuddyExpression.idle;

  // Tap escalation
  int _tapStage = 0;
  Timer? _tapResetTimer;

  // Speech bubble
  String? _speechWord;
  Timer? _speechTimer;

  // Autonomous roaming
  Timer? _roamTimer;

  // Animation controllers
  late AnimationController _bounceController;
  late Animation<double> _bounceAnim;

  late AnimationController _moveController;
  Animation<double>? _moveAnimX;
  Animation<double>? _moveAnimY;

  late AnimationController _squashController;
  late Animation<double> _squashX;
  late Animation<double> _squashY;

  // Audio
  late final AudioPlayer _audioPlayer;

  // Random
  final _rng = Random();

  // Lifecycle flag
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _audioPlayer = AudioPlayer();
    _audioPlayer.setReleaseMode(.stop);

    // Bounce (idle bob)
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _bounceAnim = Tween<double>(begin: 0, end: -6.w).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );

    // Move (position interpolation)
    _moveController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 600),
        )..addStatusListener((status) {
          if (status == .completed) {
            _landSquash();
          }
        });

    // Squash & stretch
    _squashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _squashX = Tween<double>(begin: 1.0, end: 1.22).animate(
      CurvedAnimation(parent: _squashController, curve: Curves.easeOut),
    );
    _squashY = Tween<double>(begin: 1.0, end: 0.78).animate(
      CurvedAnimation(parent: _squashController, curve: Curves.easeOut),
    );

    _scheduleRoam();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopFling();
    _flingTicker?.dispose();
    _bounceController.dispose();
    _moveController.dispose();
    _squashController.dispose();
    _roamTimer?.cancel();
    _tapResetTimer?.cancel();
    _speechTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  // Lifecycle observer
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == .paused || state == .inactive) {
      _paused = true;
      _roamTimer?.cancel();
      _tapResetTimer?.cancel();
      _speechTimer?.cancel();
      _stopFling();
      _isDragging = false;
      _dragTilt = 0.0;
      _audioPlayer.stop();
      _bounceController.stop();
    } else if (state == .resumed) {
      _paused = false;
      _bounceController.repeat(reverse: true);
      _scheduleRoam();
    }
  }

  // Screen bounds helper
  ({double minX, double maxX, double minY, double maxY}) _screenBounds() {
    final mq = MediaQuery.of(context);
    final screenW = mq.size.width;
    final screenH = mq.size.height;
    final minX = 8.0;
    final maxX = max(minX, screenW - _buddySize - 8.0);
    final minY = mq.padding.top + 8.0;
    final maxY = max(minY, screenH - _buddySize - 115.h);
    return (minX: minX, maxX: maxX, minY: minY, maxY: maxY);
  }

  // ROAMING
  void _scheduleRoam() {
    _roamTimer?.cancel();
    if (_isDragging || _isFlinging || _paused) return;
    final delay = Duration(seconds: 4 + _rng.nextInt(7)); // 4-10s
    _roamTimer = Timer(delay, _performRoam);
  }

  void _performRoam() {
    if (_paused ||
        _isDragging ||
        _isFlinging ||
        widget.pauseRoam ||
        !mounted) {
      if (widget.pauseRoam) _scheduleRoam();
      return;
    }

    final bounds = _screenBounds();
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;

    final moves = _MoveType.values;
    final move = moves[_rng.nextInt(moves.length)];

    double targetX;
    double targetY;
    Duration duration;

    switch (move) {
      case _MoveType.cornerPeek:
        final corners = [
          Offset(bounds.minX, bounds.minY),
          Offset(bounds.maxX, bounds.minY),
          Offset(bounds.minX, bounds.maxY),
          Offset(bounds.maxX, bounds.maxY),
        ];
        final corner = corners[_rng.nextInt(corners.length)];
        targetX = corner.dx;
        targetY = corner.dy;
        duration = const Duration(milliseconds: 900);
        break;

      case _MoveType.centerHop:
        targetX =
            (screenW / 2) - (_buddySize / 2) + _rng.nextDouble() * 40 - 20;
        targetY =
            (screenH / 2) - (_buddySize / 2) + _rng.nextDouble() * 60 - 30;
        duration = const Duration(milliseconds: 700);
        break;

      case _MoveType.crossDash:
        targetX = _posX < screenW / 2 ? bounds.maxX : bounds.minX;
        targetY = _posY + _rng.nextDouble() * 80 - 40;
        duration = const Duration(milliseconds: 500);
        break;

      case _MoveType.diagonalLeap:
        targetX = bounds.minX + _rng.nextDouble() * (bounds.maxX - bounds.minX);
        targetY = bounds.minY + _rng.nextDouble() * (bounds.maxY - bounds.minY);
        duration = const Duration(milliseconds: 800);
        break;
    }

    targetX = targetX.clamp(bounds.minX, bounds.maxX);
    targetY = targetY.clamp(bounds.minY, bounds.maxY);

    _animateMoveTo(targetX, targetY, duration);
    _scheduleRoam();
  }

  void _animateMoveTo(double tx, double ty, Duration duration) {
    if (!mounted) return;

    setState(() {
      _facingRight = tx > _posX;
      _expression = _BuddyExpression.jumping;
    });

    final startX = _posX;
    final startY = _posY;

    _moveController.duration = duration;
    _moveAnimX = Tween<double>(begin: startX, end: tx).animate(
      CurvedAnimation(parent: _moveController, curve: Curves.easeInOutCubic),
    );
    _moveAnimY = Tween<double>(begin: startY, end: ty).animate(
      CurvedAnimation(parent: _moveController, curve: Curves.easeInOutCubic),
    );

    _moveController.forward(from: 0).then((_) {
      if (mounted && !_isDragging && !_isFlinging) {
        setState(() {
          _posX = tx;
          _posY = ty;
          _expression = .idle;
        });
        widget.onPositionChanged?.call(Offset(_posX, _posY));
      }
    });
  }

  void _landSquash() {
    if (!mounted) return;
    _squashController.forward(from: 0).then((_) {
      if (mounted) _squashController.reverse();
    });
  }

  // DRAG & FLING RICOCHET PHYSICS

  void _onPanStart(DragStartDetails details) {
    if (_paused) return;
    _roamTimer?.cancel();
    if (_moveController.isAnimating) {
      _posX = _moveAnimX?.value ?? _posX;
      _posY = _moveAnimY?.value ?? _posY;
      _moveController.stop();
    }
    _stopFling();

    setState(() {
      _isDragging = true;
      _dragTilt = 0.0;
      _expression = _BuddyExpression.wheee;
    });
    _showSpeech('Whoa');
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_isDragging || _paused || !mounted) return;

    final bounds = _screenBounds();
    setState(() {
      _posX = (_posX + details.delta.dx).clamp(bounds.minX, bounds.maxX);
      _posY = (_posY + details.delta.dy).clamp(bounds.minY, bounds.maxY);
      if (details.delta.dx.abs() > 0.5) {
        _facingRight = details.delta.dx > 0;
      }
      _dragTilt = (details.delta.dx * 0.025).clamp(-0.35, 0.35);
    });
    widget.onPositionChanged?.call(Offset(_posX, _posY));
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_isDragging || !mounted) return;

    final velocity = details.velocity.pixelsPerSecond;
    final speed = hypot(velocity.dx, velocity.dy);

    setState(() {
      _isDragging = false;
      _dragTilt = 0.0;
    });

    if (speed > 80.0) {
      _startFling(velocity.dx, velocity.dy);
    } else {
      setState(() => _expression = _BuddyExpression.idle);
      _landSquash();
      _scheduleRoam();
    }
  }

  double hypot(double dx, double dy) => sqrt(dx * dx + dy * dy);

  void _startFling(double vx, double vy) {
    _stopFling();
    _vx = vx.clamp(-2400.0, 2400.0);
    _vy = vy.clamp(-2400.0, 2400.0);
    _isFlinging = true;
    _lastFlingElapsed = Duration.zero;
    _expression = _BuddyExpression.wheee;
    if (_vx.abs() > 5.0) {
      _facingRight = _vx > 0;
    }
    _showSpeech('Wheee');

    _flingTicker ??= createTicker(_onFlingTick);
    _flingTicker!.start();
  }

  void _stopFling() {
    _isFlinging = false;
    _vx = 0.0;
    _vy = 0.0;
    _lastFlingElapsed = Duration.zero;
    if (_flingTicker?.isActive ?? false) {
      _flingTicker!.stop();
    }
  }

  void _onFlingTick(Duration elapsed) {
    if (!mounted || _paused || !_isFlinging) {
      _stopFling();
      return;
    }

    final double dt;
    if (_lastFlingElapsed == Duration.zero) {
      dt = 1 / 60;
    } else {
      dt = ((elapsed - _lastFlingElapsed).inMicroseconds / 1000000.0).clamp(
        0.001,
        0.05,
      );
    }
    _lastFlingElapsed = elapsed;

    final bounds = _screenBounds();
    double nextX = _posX + _vx * dt;
    double nextY = _posY + _vy * dt;
    bool bounced = false;

    const double restitution = 0.78;

    // Left / Right edge ricochet
    if (nextX <= bounds.minX) {
      nextX = bounds.minX;
      _vx = _vx.abs() * restitution;
      _facingRight = true;
      bounced = true;
    } else if (nextX >= bounds.maxX) {
      nextX = bounds.maxX;
      _vx = -_vx.abs() * restitution;
      _facingRight = false;
      bounced = true;
    }

    // Top / Bottom edge ricochet
    if (nextY <= bounds.minY) {
      nextY = bounds.minY;
      _vy = _vy.abs() * restitution;
      bounced = true;
    } else if (nextY >= bounds.maxY) {
      nextY = bounds.maxY;
      _vy = -_vy.abs() * restitution;
      bounced = true;
    }

    // Air friction damping
    final double damping = pow(0.16, dt).toDouble();
    _vx *= damping;
    _vy *= damping;

    if (bounced) {
      _landSquash();
    }

    final speed = hypot(_vx, _vy);
    if (speed < 25.0) {
      _stopFling();
      setState(() {
        _posX = nextX;
        _posY = nextY;
        _expression = _BuddyExpression.idle;
      });
      widget.onPositionChanged?.call(Offset(_posX, _posY));
      _scheduleRoam();
    } else {
      setState(() {
        _posX = nextX;
        _posY = nextY;
      });
      widget.onPositionChanged?.call(Offset(_posX, _posY));
    }
  }

  // TAP ESCALATION (2 stages only)

  void _onTap() {
    if (_paused || _isDragging) return;
    _stopFling();

    _tapStage++;
    _tapResetTimer?.cancel();
    _tapResetTimer = Timer(const Duration(seconds: 20), () {
      _tapStage = 0;
    });

    _landSquash();

    switch (_tapStage) {
      case 1:
        setState(() => _expression = _BuddyExpression.pleading);
        _showSpeech('Mercy');
        _playAudio('er7m_omy.mp3');
        break;

      case >= 2:
        setState(() => _expression = _BuddyExpression.resigned);
        _showSpeech('Fine');
        _playAudio('mashy.mp3');
        _tapStage = 0;
        final bounds = _screenBounds();
        final screenW = MediaQuery.of(context).size.width;
        final escapeX = _posX < screenW / 2 ? bounds.maxX : bounds.minX;
        _animateMoveTo(escapeX, _posY, const Duration(milliseconds: 400));
        break;

      default:
        break;
    }

    // Reset expression after 2.5s
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted &&
          !_isDragging &&
          !_isFlinging &&
          _expression != _BuddyExpression.jumping) {
        setState(() => _expression = _BuddyExpression.idle);
      }
    });
  }

  // SPEECH BUBBLE

  void _showSpeech(String word) {
    _speechTimer?.cancel();
    setState(() => _speechWord = word);
    _speechTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _speechWord = null);
    });
  }

  // AUDIO

  Future<void> _playAudio(String filename) async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('sounds/$filename'));
    } catch (_) {
      // Silently fail — audio is non-critical
    }
  }

  // BUILD

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _bounceAnim,
        _moveController,
        _squashController,
      ]),
      builder: (context, _) {
        final currentX = _moveController.isAnimating
            ? (_moveAnimX?.value ?? _posX)
            : _posX;
        final currentY = _moveController.isAnimating
            ? (_moveAnimY?.value ?? _posY)
            : _posY;
        final bounceOffset =
            (_moveController.isAnimating || _isDragging || _isFlinging)
            ? 0.0
            : _bounceAnim.value;
        final activeSpeech = widget.externalSpeech ?? _speechWord;
        final facing = widget.externalFacingRight ?? _facingRight;

        return Positioned(
          left: currentX,
          top: currentY + bounceOffset,
          child: GestureDetector(
            onTap: _onTap,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            behavior: .opaque,
            child: Transform.rotate(
              angle: _dragTilt,
              child: Transform(
                alignment: .bottomCenter,
                transform: Matrix4.diagonal3Values(
                  _squashX.value,
                  _squashY.value,
                  1.0,
                ),
                child: Column(
                  mainAxisSize: .min,
                  children: [
                    // Speech bubble
                    if (activeSpeech != null) _buildSpeechBubble(activeSpeech),
                    // Pixel buddy
                    Transform.flip(
                      flipX: !facing,
                      child: SizedBox(
                        width: _buddySize,
                        height: _buddySize,
                        child: CustomPaint(
                          painter: _BuddyPainter(
                            expression: _expression,
                            darkNavy: _darkNavy,
                            mediumBlue: _mediumBlue,
                            brightBlue: _brightBlue,
                            white: _white,
                            lightCyan: _lightCyan,
                            gold: _gold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSpeechBubble(String word) {
    return Container(
      margin: .only(bottom: 4.h),
      padding: .symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: .circular(12.r),
        boxShadow: [
          BoxShadow(
            color: _darkNavy.withValues(alpha: 0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        word,
        style: TextStyle(
          fontFamily: 'BrunoAceSC',
          fontSize: 11.sp,
          color: _darkNavy,
          fontWeight: .bold,
        ),
      ),
    );
  }
}

// PIXEL ART PAINTER

class _BuddyPainter extends CustomPainter {
  _BuddyPainter({
    required this.expression,
    required this.darkNavy,
    required this.mediumBlue,
    required this.brightBlue,
    required this.white,
    required this.lightCyan,
    required this.gold,
  });

  final _BuddyExpression expression;
  final Color darkNavy;
  final Color mediumBlue;
  final Color brightBlue;
  final Color white;
  final Color lightCyan;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final cellW = size.width / 8;
    final cellH = size.height / 10;

    void pixel(int col, int row, Color color) {
      final paint = Paint()..color = color;
      canvas.drawRect(
        Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH),
        paint,
      );
    }

    // Body (rows 4-8)
    for (int r = 4; r <= 8; r++) {
      for (int c = 2; c <= 5; c++) {
        pixel(c, r, mediumBlue);
      }
    }

    // Head (rows 1-3)
    for (int c = 2; c <= 5; c++) {
      pixel(c, 1, brightBlue);
      pixel(c, 2, brightBlue);
      pixel(c, 3, brightBlue);
    }
    // Head top accent
    pixel(3, 0, lightCyan);
    pixel(4, 0, lightCyan);

    // Eyes
    switch (expression) {
      case _BuddyExpression.idle:
      case _BuddyExpression.jumping:
        pixel(3, 2, white);
        pixel(4, 2, white);
        break;

      case _BuddyExpression.pleading:
        pixel(3, 2, white);
        pixel(4, 2, white);
        pixel(3, 1, lightCyan);
        pixel(4, 1, lightCyan);
        break;

      case _BuddyExpression.resigned:
        pixel(3, 2, darkNavy);
        pixel(4, 2, darkNavy);
        break;

      case _BuddyExpression.wheee:
        pixel(3, 2, gold);
        pixel(4, 2, gold);
        pixel(3, 1, white);
        pixel(4, 1, white);
        break;
    }

    // Mouth
    switch (expression) {
      case _BuddyExpression.idle:
      case _BuddyExpression.jumping:
        pixel(3, 3, gold);
        pixel(4, 3, gold);
        break;

      case _BuddyExpression.pleading:
        pixel(3, 3, white);
        pixel(4, 3, white);
        break;

      case _BuddyExpression.resigned:
        pixel(4, 3, darkNavy);
        break;

      case _BuddyExpression.wheee:
        pixel(3, 3, white);
        pixel(4, 3, white);
        pixel(5, 3, gold);
        break;
    }

    // Arms
    pixel(1, 5, brightBlue);
    pixel(1, 6, brightBlue);
    pixel(6, 5, brightBlue);
    pixel(6, 6, brightBlue);

    if (expression == _BuddyExpression.pleading ||
        expression == _BuddyExpression.wheee) {
      pixel(1, 4, brightBlue);
      pixel(6, 4, brightBlue);
    }

    // Legs
    pixel(2, 9, darkNavy);
    pixel(3, 9, darkNavy);
    pixel(4, 9, darkNavy);
    pixel(5, 9, darkNavy);

    // Briefcase (job seeker identity)
    pixel(0, 7, gold);
    pixel(0, 8, gold);
    pixel(1, 7, gold);
    pixel(1, 8, gold);

    // Outline accents
    pixel(2, 0, darkNavy);
    pixel(5, 0, darkNavy);
    pixel(1, 1, darkNavy);
    pixel(6, 1, darkNavy);
    pixel(7, 5, darkNavy);
    pixel(0, 5, darkNavy);
  }

  @override
  bool shouldRepaint(covariant _BuddyPainter oldDelegate) {
    return oldDelegate.expression != expression;
  }
}
