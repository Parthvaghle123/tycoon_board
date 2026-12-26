import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/city_scene_painter.dart';
import '../../../../core/widgets/game_title.dart';
import '../widgets/loading_bar.dart';

/// First page of the app. Its first frame is the picture that the phone shows
/// while Flutter starts: `LaunchView.kt` on Android and
/// `LaunchScreen.storyboard` on iOS. Keep their layouts the same.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.onFinished});

  static const duration = Duration(milliseconds: 2400);

  /// The same as in `colors.xml`.
  static const background = Color(0xFF3B2A9E);
  static const _boardAspect = 1374 / 1145;

  /// Called once the bar is full.
  final VoidCallback onFinished;

  /// Loads the board, so that it is there in the very first frame.
  static Future<void> precache() async {
    final loaded = Completer<void>();
    final stream = const AssetImage(AppAssets.onboardingBoard)
        .resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener(
      (image, _) {
        image.dispose();
        if (!loaded.isCompleted) loaded.complete();
      },
      // The page then shows without the board.
      onError: (_, _) {
        if (!loaded.isCompleted) loaded.complete();
      },
    );
    stream.addListener(listener);
    await loaded.future.timeout(const Duration(seconds: 1), onTimeout: () {});
    stream.removeListener(listener);
  }

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: SplashPage.duration,
  );

  @override
  void initState() {
    super.initState();
    _time.forward().whenComplete(() {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  /// How far a part of the animation is, which runs from [begin] to [end].
  double _part(double begin, double end, [Curve curve = Curves.easeOutCubic]) =>
      Interval(begin, end, curve: curve).transform(_time.value);

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: SplashPage.background,
      body: LayoutBuilder(
        builder: (context, constraints) => AnimatedBuilder(
          animation: _time,
          builder: (context, _) => _buildScene(
            context,
            constraints.biggest,
            MediaQuery.paddingOf(context),
          ),
        ),
      ),
    ),
  );

  Widget _buildScene(BuildContext context, Size size, EdgeInsets padding) {
    final width = math.min(size.width - 32, 520.0);
    final left = (size.width - width) / 2;
    final titleTop = padding.top + size.height * 0.05;
    final titleHeight = math.min(size.height * 0.23, width * 0.46);
    final barTop = size.height - padding.bottom - size.height * 0.05 - 92;

    final space = Rect.fromLTRB(
      left,
      titleTop + titleHeight + 8,
      left + width,
      barTop - 8,
    );
    final boardWidth = math.min(
      space.width,
      math.max(space.height, 0) * SplashPage._boardAspect,
    );

    // Floats up and down once.
    final float = math.sin(_time.value * 2 * math.pi) * -6;

    return Stack(
      children: [
        Positioned.fill(
          child: const RepaintBoundary(
            child: CustomPaint(painter: CityScenePainter()),
          ),
        ),
        Positioned.fromRect(
          rect: Rect.fromCenter(
            center: space.center.translate(0, float),
            width: boardWidth,
            height: boardWidth / SplashPage._boardAspect,
          ),
          child: Image.asset(
            AppAssets.onboardingBoard,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
        Positioned.fromRect(
          rect: Rect.fromLTWH(left, titleTop, width, titleHeight),
          child: const FittedBox(child: GameTitle()),
        ),
        Positioned(
          top: barTop,
          left: left + width * 0.08,
          width: width * 0.84,
          child: Opacity(
            opacity: _part(0, 0.14),
            child: Column(
              children: [
                LoadingBar(progress: _part(0.08, 0.96, Curves.easeInOut)),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Buy Properties • Build • Trade • Win',
                    textScaler: TextScaler.noScaling,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
