import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/di/dependency_injection.dart';
import 'package:joby/features/users/robot/screens/joby_pixel_buddy.dart';
import 'package:joby/features/users/robot/widgets/pixel_pet_painter.dart';
import 'package:joby/features/users/store/data/models/pixel_pet_model.dart';
import 'package:joby/features/users/store/data/repos/store_repo.dart';

class CompanionStage extends StatefulWidget {
  const CompanionStage({super.key});

  @override
  State<CompanionStage> createState() => _CompanionStageState();
}

class _CompanionStageState extends State<CompanionStage> {
  final StoreRepo _storeRepo = getIt<StoreRepo>();
  StreamSubscription<List<String>>? _activePetsSub;
  StreamSubscription<bool>? _buddyEnabledSub;
  List<String> _activePetIds = const [];
  bool _buddyEnabled = true;

  // Shared positions for proximity dialogue detection
  final Map<String, Offset> _positions = {};
  final Map<String, String?> _dialogueOverrides = {};
  final Map<String, bool?> _facingOverrides = {};
  DateTime _lastDialogueTime = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isDialoguing = false;
  final _rng = Random();

  static const List<(String, String)> _genericPairs = [
    ('Hi', 'Yo'),
    ('Race', 'Go'),
    ('Cool', 'Nice'),
    ('Hey', 'Sup'),
  ];

  @override
  void initState() {
    super.initState();
    _activePetIds = _storeRepo.currentActivePets;
    _buddyEnabled = _storeRepo.currentBuddyEnabled;

    _activePetsSub = _storeRepo.activePetsStream.listen((pets) {
      if (mounted) {
        setState(() {
          _activePetIds = pets.take(2).toList();
          _positions.removeWhere(
            (key, _) => key != 'buddy' && !_activePetIds.contains(key),
          );
        });
      }
    });

    _buddyEnabledSub = _storeRepo.buddyEnabledStream.listen((enabled) {
      if (mounted) {
        setState(() {
          _buddyEnabled = enabled;
          if (!enabled) _positions.remove('buddy');
        });
      }
    });

    _storeRepo.fetchStoreSnapshot();
  }

  @override
  void dispose() {
    _activePetsSub?.cancel();
    _buddyEnabledSub?.cancel();
    super.dispose();
  }

  void _onCompanionMoved(String id, Offset pos) {
    _positions[id] = pos;
    _checkProximityDialogue();
  }

  void _checkProximityDialogue() {
    if (_isDialoguing || _positions.length < 2) return;
    if (DateTime.now().difference(_lastDialogueTime).inSeconds < 12) return;

    final keys = _positions.keys.toList();
    for (int i = 0; i < keys.length; i++) {
      for (int j = i + 1; j < keys.length; j++) {
        final a = keys[i];
        final b = keys[j];
        final posA = _positions[a]!;
        final posB = _positions[b]!;
        if ((posA - posB).distance < 80.w) {
          _triggerDialogue(a, b, posA, posB);
          return;
        }
      }
    }
  }

  Future<void> _triggerDialogue(
    String idA,
    String idB,
    Offset posA,
    Offset posB,
  ) async {
    _isDialoguing = true;
    _lastDialogueTime = DateTime.now();

    final petA = PixelPetModel.byId(idA);
    final petB = PixelPetModel.byId(idB);

    final String wordA;
    final String wordB;
    if (petA != null && petB != null) {
      wordA = petA.soundWord;
      wordB = petB.soundWord;
    } else if (petA != null) {
      wordA = petA.soundWord;
      wordB = _genericPairs[_rng.nextInt(_genericPairs.length)].$2;
    } else if (petB != null) {
      wordA = _genericPairs[_rng.nextInt(_genericPairs.length)].$1;
      wordB = petB.soundWord;
    } else {
      final pair = _genericPairs[_rng.nextInt(_genericPairs.length)];
      wordA = pair.$1;
      wordB = pair.$2;
    }

    if (!mounted) return;
    setState(() {
      _facingOverrides[idA] = posB.dx >= posA.dx;
      _facingOverrides[idB] = posA.dx >= posB.dx;
      _dialogueOverrides[idA] = wordA;
    });

    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    setState(() {
      _dialogueOverrides[idA] = null;
      _dialogueOverrides[idB] = wordB;
    });

    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() {
      _dialogueOverrides.remove(idA);
      _dialogueOverrides.remove(idB);
      _facingOverrides.remove(idA);
      _facingOverrides.remove(idB);
      _isDialoguing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Strict mutual exclusivity: either JOBY Buddy solo OR up to 2 Pixel Pets.
    if (_buddyEnabled) {
      return Stack(
        children: [
          JobyPixelBuddy(
            externalSpeech: _dialogueOverrides['buddy'],
            externalFacingRight: _facingOverrides['buddy'],
            pauseRoam: _dialogueOverrides.containsKey('buddy'),
            onPositionChanged: (pos) => _onCompanionMoved('buddy', pos),
          ),
        ],
      );
    }

    final activeModels = _activePetIds
        .map(PixelPetModel.byId)
        .whereType<PixelPetModel>()
        .take(2)
        .toList();

    if (activeModels.isEmpty) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        for (int i = 0; i < activeModels.length; i++)
          _PixelPetCompanion(
            key: ValueKey('pet_${activeModels[i].id}'),
            pet: activeModels[i],
            initialOffsetIndex: i,
            externalSpeech: _dialogueOverrides[activeModels[i].id],
            externalFacingRight: _facingOverrides[activeModels[i].id],
            pauseRoam: _dialogueOverrides.containsKey(activeModels[i].id),
            onPositionChanged: (pos) =>
                _onCompanionMoved(activeModels[i].id, pos),
          ),
      ],
    );
  }
}

class _PixelPetCompanion extends StatefulWidget {
  final PixelPetModel pet;
  final int initialOffsetIndex;
  final String? externalSpeech;
  final bool? externalFacingRight;
  final bool pauseRoam;
  final ValueChanged<Offset>? onPositionChanged;

  const _PixelPetCompanion({
    super.key,
    required this.pet,
    required this.initialOffsetIndex,
    this.externalSpeech,
    this.externalFacingRight,
    this.pauseRoam = false,
    this.onPositionChanged,
  });

  @override
  State<_PixelPetCompanion> createState() => _PixelPetCompanionState();
}

class _PixelPetCompanionState extends State<_PixelPetCompanion>
    with TickerProviderStateMixin {
  double get _petSize => 48.w;

  late double _posX;
  late double _posY;
  bool _facingRight = true;
  bool _isDragging = false;
  bool _isFlinging = false;
  double _vx = 0.0;
  double _vy = 0.0;
  double _dragTilt = 0.0;
  String? _localSpeech;

  Timer? _roamTimer;
  Timer? _speechTimer;
  Ticker? _flingTicker;
  Duration _lastFlingElapsed = Duration.zero;

  late AnimationController _bounceController;
  late Animation<double> _bounceAnim;
  late AnimationController _moveController;
  Animation<double>? _moveAnimX;
  Animation<double>? _moveAnimY;
  late AnimationController _squashController;
  late Animation<double> _squashX;
  late Animation<double> _squashY;

  final _rng = Random();

  @override
  void initState() {
    super.initState();
    _posX = widget.initialOffsetIndex == 0 ? 90.0 : 210.0;
    _posY = widget.initialOffsetIndex == 0 ? 280.0 : 340.0;

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _bounceAnim = Tween<double>(begin: 0, end: -5.w).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );

    _moveController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 650),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            _landSquash();
          }
        });

    _squashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
    _squashX = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _squashController, curve: Curves.easeOut),
    );
    _squashY = Tween<double>(begin: 1.0, end: 0.8).animate(
      CurvedAnimation(parent: _squashController, curve: Curves.easeOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onPositionChanged?.call(Offset(_posX, _posY));
      _scheduleRoam();
    });
  }

  @override
  void dispose() {
    _roamTimer?.cancel();
    _speechTimer?.cancel();
    _flingTicker?.dispose();
    _bounceController.dispose();
    _moveController.dispose();
    _squashController.dispose();
    super.dispose();
  }

  ({double minX, double maxX, double minY, double maxY}) _screenBounds() {
    final mq = MediaQuery.of(context);
    final minX = 8.0;
    final maxX = max(minX, mq.size.width - _petSize - 8.0);
    final minY = mq.padding.top + 8.0;
    final maxY = max(minY, mq.size.height - _petSize - 115.h);
    return (minX: minX, maxX: maxX, minY: minY, maxY: maxY);
  }

  void _scheduleRoam() {
    _roamTimer?.cancel();
    if (_isDragging || _isFlinging) return;
    _roamTimer = Timer(Duration(seconds: 3 + _rng.nextInt(5)), _performRoam);
  }

  void _performRoam() {
    if (!mounted || _isDragging || _isFlinging || widget.pauseRoam) {
      _scheduleRoam();
      return;
    }

    final bounds = _screenBounds();
    final tx = bounds.minX + _rng.nextDouble() * (bounds.maxX - bounds.minX);
    final ty = bounds.minY + _rng.nextDouble() * (bounds.maxY - bounds.minY);

    setState(() => _facingRight = tx >= _posX);

    _moveAnimX = Tween<double>(begin: _posX, end: tx).animate(
      CurvedAnimation(parent: _moveController, curve: Curves.easeInOutCubic),
    );
    _moveAnimY = Tween<double>(begin: _posY, end: ty).animate(
      CurvedAnimation(parent: _moveController, curve: Curves.easeInOutCubic),
    );

    _moveController.forward(from: 0).then((_) {
      if (mounted && !_isDragging && !_isFlinging) {
        setState(() {
          _posX = tx;
          _posY = ty;
        });
        widget.onPositionChanged?.call(Offset(_posX, _posY));
      }
    });
    _scheduleRoam();
  }

  void _landSquash() {
    if (!mounted) return;
    _squashController.forward(from: 0).then((_) {
      if (mounted) _squashController.reverse();
    });
  }

  void _showLocalSpeech(String word) {
    _speechTimer?.cancel();
    setState(() => _localSpeech = word);
    _speechTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _localSpeech = null);
    });
  }

  void _onTap() {
    _landSquash();
    _showLocalSpeech(widget.pet.soundWord);
  }

  void _onPanStart(DragStartDetails details) {
    _roamTimer?.cancel();
    if (_moveController.isAnimating) {
      _posX = _moveAnimX?.value ?? _posX;
      _posY = _moveAnimY?.value ?? _posY;
      _moveController.stop();
    }
    _flingTicker?.stop();
    setState(() {
      _isDragging = true;
      _isFlinging = false;
      _dragTilt = 0.0;
    });
    _showLocalSpeech(widget.pet.soundWord);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_isDragging || !mounted) return;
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
    final v = details.velocity.pixelsPerSecond;
    final speed = sqrt(v.dx * v.dx + v.dy * v.dy);
    setState(() {
      _isDragging = false;
      _dragTilt = 0.0;
    });

    if (speed > 80.0) {
      _vx = v.dx.clamp(-2200.0, 2200.0);
      _vy = v.dy.clamp(-2200.0, 2200.0);
      _isFlinging = true;
      _lastFlingElapsed = Duration.zero;
      _flingTicker ??= createTicker(_onFlingTick);
      _flingTicker!.start();
    } else {
      _landSquash();
      _scheduleRoam();
    }
  }

  void _onFlingTick(Duration elapsed) {
    if (!mounted || !_isFlinging) {
      _flingTicker?.stop();
      return;
    }
    final dt = _lastFlingElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastFlingElapsed).inMicroseconds / 1000000.0).clamp(
            0.001,
            0.05,
          );
    _lastFlingElapsed = elapsed;

    final bounds = _screenBounds();
    double nx = _posX + _vx * dt;
    double ny = _posY + _vy * dt;
    bool bounced = false;
    const restitution = 0.78;

    if (nx <= bounds.minX) {
      nx = bounds.minX;
      _vx = _vx.abs() * restitution;
      _facingRight = true;
      bounced = true;
    } else if (nx >= bounds.maxX) {
      nx = bounds.maxX;
      _vx = -_vx.abs() * restitution;
      _facingRight = false;
      bounced = true;
    }

    if (ny <= bounds.minY) {
      ny = bounds.minY;
      _vy = _vy.abs() * restitution;
      bounced = true;
    } else if (ny >= bounds.maxY) {
      ny = bounds.maxY;
      _vy = _vy.abs() * -restitution;
      bounced = true;
    }

    final damping = pow(0.16, dt).toDouble();
    _vx *= damping;
    _vy *= damping;

    if (bounced) _landSquash();

    if (sqrt(_vx * _vx + _vy * _vy) < 25.0) {
      _isFlinging = false;
      _flingTicker?.stop();
      setState(() {
        _posX = nx;
        _posY = ny;
      });
      widget.onPositionChanged?.call(Offset(_posX, _posY));
      _scheduleRoam();
    } else {
      setState(() {
        _posX = nx;
        _posY = ny;
      });
      widget.onPositionChanged?.call(Offset(_posX, _posY));
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSpeech = widget.externalSpeech ?? _localSpeech;
    final facing = widget.externalFacingRight ?? _facingRight;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _bounceAnim,
        _moveController,
        _squashController,
      ]),
      builder: (context, _) {
        final x = _moveController.isAnimating
            ? (_moveAnimX?.value ?? _posX)
            : _posX;
        final y = _moveController.isAnimating
            ? (_moveAnimY?.value ?? _posY)
            : _posY;
        final bob = (_moveController.isAnimating || _isDragging || _isFlinging)
            ? 0.0
            : _bounceAnim.value;

        return Positioned(
          left: x,
          top: y + bob,
          child: GestureDetector(
            onTap: _onTap,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            behavior: HitTestBehavior.opaque,
            child: Transform.rotate(
              angle: _dragTilt,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(
                  _squashX.value,
                  _squashY.value,
                  1.0,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (activeSpeech != null)
                      Container(
                        margin: EdgeInsets.only(bottom: 3.h),
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          activeSpeech,
                          style: TextStyle(
                            fontFamily: 'BrunoAceSC',
                            fontSize: 10.sp,
                            fontWeight: .bold,
                            color: const Color(0xFF0A2540),
                          ),
                        ),
                      ),
                    Transform.flip(
                      flipX: !facing,
                      child: SizedBox(
                        width: _petSize,
                        height: _petSize,
                        child: CustomPaint(
                          painter: PixelPetPainter(
                            type: widget.pet.type,
                            isExcited:
                                _isDragging ||
                                _isFlinging ||
                                activeSpeech != null,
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
}
