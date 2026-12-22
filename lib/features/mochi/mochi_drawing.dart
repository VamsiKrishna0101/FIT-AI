import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

import 'mochi_drawings.g.dart';
import 'mochi_flavour.dart';

/// The faces Mochi can make.
///
/// The last three are how Matcha, Ube and Mango look at rest.
enum MochiFace { calm, happy, sleepy, proud, pumped, wow, zen, bright, fierce }

/// How Mochi is posed in one frame.
class MochiPose {
  /// The face to show, or null for the outfit's own face.
  final MochiFace? face;

  /// 1 with eyes wide open, 0 closed (a blink).
  final double open;

  /// Where the eyes look, in drawing units.
  final Offset gaze;

  /// Shows an open, speaking mouth.
  final bool talking;

  /// How far the left and right arm are raised, 0 to 1, and their wobble.
  final double left, right, wobble;
  const MochiPose(
      {this.face,
      this.open = 1,
      this.gaze = Offset.zero,
      this.talking = false,
      this.left = 0,
      this.right = 0,
      this.wobble = 0});
}

/// Mochi in one outfit and flavour, ready to paint.
///
/// The steps come from the approved drawings (see tool/export_mochi_art.py)
/// and stay vectors, so Mochi is sharp at every size. Everything is drawn in
/// a [size] box with Mochi's feet on [ground].
class MochiDrawing {
  static const size = Size(400, 350);
  static const ground = 329.0;

  /// The plain Mochi, without an outfit.
  static const bare = 'none';

  final MochiFlavour flavour;
  final MochiFace restingFace;
  final List<_Step> _steps;
  MochiDrawing._(this.flavour, this.restingFace, this._steps);

  static final _cache = <(String, MochiFlavour), MochiDrawing>{};

  /// How [item] from the shop is drawn. The rank look grows with the rank.
  static String art(String item, String rank) =>
      item == 'rank' ? 'rank-$rank' : item;

  static bool has(String look) =>
      _plain.contains(look) ||
      mochiDrawings.containsKey(look) ||
      mochiDrawings.containsKey('$look/${MochiFlavour.peach.name}');

  /// Looks that are the plain Mochi: E rank has earned nothing to wear yet.
  static const _plain = {bare, 'rank', 'rank-E'};

  /// The colour behind an item in the shop.
  static Color colour(String item) =>
      Color(mochiColours[item.startsWith('rank') ? 'rank' : item] ??
          mochiColours['pump']!);

  /// Unknown looks (from a newer server) show the plain Mochi.
  factory MochiDrawing.of(String outfit, MochiFlavour flavour) {
    final look =
        _plain.contains(outfit) || !has(outfit) ? bare : outfit;
    return _cache.putIfAbsent((look, flavour), () {
      final source =
          mochiDrawings['$look/${flavour.name}'] ?? mochiDrawings[look]!;
      final steps = _read(jsonDecode(source) as List, flavour);
      final plain = look == bare || look.startsWith('rank-');
      final face = plain ? _own(flavour) : _faceIn(steps);
      return MochiDrawing._(flavour, face, steps);
    });
  }

  /// Every flavour has its own resting face when it wears nothing.
  static MochiFace _own(MochiFlavour flavour) => switch (flavour) {
        MochiFlavour.peach => MochiFace.calm,
        MochiFlavour.matcha => MochiFace.zen,
        MochiFlavour.ube => MochiFace.bright,
        MochiFlavour.mango => MochiFace.fierce,
      };

  static MochiFace _faceIn(List<_Step> steps) {
    MochiFace? find(List<_Step> list) {
      for (final s in list) {
        if (s is _FaceStep) return s.face;
        if (s is _Group) {
          final inner = find(s.steps);
          if (inner != null) return inner;
        }
      }
      return null;
    }

    return find(steps) ?? MochiFace.calm;
  }

  void paint(Canvas canvas, [MochiPose pose = const MochiPose()]) {
    for (final s in _steps) {
      s.paint(canvas, this, pose);
    }
  }

  static List<_Step> _read(List list, MochiFlavour flavour) {
    double n(Object? v) => (v as num).toDouble();
    Color colour(String c, Object? alpha) => (c.startsWith('s')
            ? flavour.body[int.parse(c.substring(1))]
            : Color(int.parse('ff$c', radix: 16)))
        .withValues(alpha: n(alpha));

    Paint paintOf(List p, Object? blur) {
      final out = Paint()..isAntiAlias = true;
      if (p[0] == 'r' || p[0] == 'l') {
        final box = (p[1] as List).map(n).toList();
        final at = (p[2] as List).map(n).toList();
        final stops = p[3] as List;
        final colours = [for (final s in stops) colour(s[1] as String, s[2])];
        final offsets = [for (final s in stops) n(s[0])];
        if (p[0] == 'r') {
          // The gradient follows the shape's box, so it can be an ellipse.
          final m = Matrix4.identity()
            ..setEntry(0, 0, box[2])
            ..setEntry(1, 1, box[3])
            ..setEntry(0, 3, box[0])
            ..setEntry(1, 3, box[1]);
          out.shader = ui.Gradient.radial(Offset(at[0], at[1]), at[2], colours,
              offsets, TileMode.clamp, m.storage);
        } else {
          Offset point(int i) =>
              Offset(box[0] + at[i] * box[2], box[1] + at[i + 1] * box[3]);
          out.shader = ui.Gradient.linear(point(0), point(2), colours, offsets);
        }
      } else {
        out.color = colour(p[0] as String, p[1]);
      }
      if (n(blur) > 0) {
        out.maskFilter = MaskFilter.blur(BlurStyle.normal, n(blur));
      }
      return out;
    }

    return [
      for (final s in list.cast<List>())
        switch (s[0] as String) {
          'p' => _PathStep(
              parseSvgPathData(s[1] as String), paintOf(s[2] as List, s[3])),
          's' => _PathStep(
              s[6] is List
                  ? dashPath(parseSvgPathData(s[1] as String),
                      dashArray:
                          CircularIntervalList((s[6] as List).map(n).toList()))
                  : parseSvgPathData(s[1] as String),
              paintOf(s[2] as List, s[3])
                ..style = PaintingStyle.stroke
                ..strokeWidth = n(s[4])
                ..strokeCap = s[5] == 1 ? StrokeCap.round : StrokeCap.butt
                ..strokeJoin = s[5] == 1 ? StrokeJoin.round : StrokeJoin.miter),
          'g' => _Group(
              s[1] is List ? _matrix((s[1] as List).map(n).toList()) : null,
              s[2] is String ? parseSvgPathData(s[2] as String) : null,
              _read(s[3] as List, flavour)),
          'a' => _ArmStep(n(s[1]), n(s[2]), Offset(n(s[3]), n(s[4])),
              _read(s[5] as List, flavour)),
          'f' => _FaceStep(n(s[1]), MochiFace.values.byName(s[2] as String),
              colour(s[3] as String, 1), colour(s[4] as String, .62)),
          't' => _TextStep(s[1] as String, Offset(n(s[2]), n(s[3])), n(s[4]),
              colour(s[5] as String, 1)),
          final other => throw FormatException('Unknown Mochi step $other'),
        }
    ];
  }

  static Matrix4 _matrix(List<double> m) => Matrix4.identity()
    ..setEntry(0, 0, m[0])
    ..setEntry(1, 0, m[1])
    ..setEntry(0, 1, m[2])
    ..setEntry(1, 1, m[3])
    ..setEntry(0, 3, m[4])
    ..setEntry(1, 3, m[5]);
}

sealed class _Step {
  const _Step();
  void paint(Canvas canvas, MochiDrawing mochi, MochiPose pose);
}

class _PathStep extends _Step {
  final Path path;
  final Paint style;
  const _PathStep(this.path, this.style);

  @override
  void paint(Canvas canvas, MochiDrawing mochi, MochiPose pose) =>
      canvas.drawPath(path, style);
}

class _Group extends _Step {
  final Matrix4? matrix;
  final Path? clip;
  final List<_Step> steps;
  const _Group(this.matrix, this.clip, this.steps);

  @override
  void paint(Canvas canvas, MochiDrawing mochi, MochiPose pose) {
    canvas.save();
    if (matrix != null) canvas.transform(matrix!.storage);
    if (clip != null) canvas.clipPath(clip!);
    for (final s in steps) {
      s.paint(canvas, mochi, pose);
    }
    canvas.restore();
  }
}

/// An arm. One drawn raised is holding something, so it stays put.
class _ArmStep extends _Step {
  final double side, raised;
  final Offset at;
  final List<_Step> steps;
  const _ArmStep(this.side, this.raised, this.at, this.steps);

  @override
  void paint(Canvas canvas, MochiDrawing mochi, MochiPose pose) {
    final holding = raised == 1;
    final up = holding ? 1.0 : (side < 0 ? pose.left : pose.right);
    canvas.save();
    canvas.translate(at.dx, at.dy + (raised - up) * 40);
    canvas.rotate(
        side * ((32 - 80 * up) * math.pi / 180 + (holding ? 0 : pose.wobble)));
    canvas.translate(-at.dx, -at.dy);
    for (final s in steps) {
      s.paint(canvas, mochi, pose);
    }
    canvas.restore();
  }
}

/// The letter on a rank medal, centred on [at].
class _TextStep extends _Step {
  final String text;
  final Offset at;
  final double size;
  final Color colour;
  const _TextStep(this.text, this.at, this.size, this.colour);

  @override
  void paint(Canvas canvas, MochiDrawing mochi, MochiPose pose) {
    final painter = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
            text: text,
            style: TextStyle(
                fontFamily: 'Inter',
                fontSize: size,
                height: 1,
                fontWeight: FontWeight.w700,
                color: colour)))
      ..layout();
    final base =
        painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    painter.paint(canvas, at - Offset(painter.width / 2, base));
    painter.dispose();
  }
}

class _FaceStep extends _Step {
  final double dy;
  final MochiFace face;
  final Color _ink, _blush;
  const _FaceStep(this.dy, this.face, this._ink, this._blush);

  static const _tongue = Color(0xFFFF7A96);
  static const _left = 157.0, _right = 243.0, _eyes = 220.0;

  @override
  void paint(Canvas canvas, MochiDrawing mochi, MochiPose pose) {
    canvas.save();
    canvas.translate(0, dy);
    final blush = Paint()
      ..color = _blush
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
    for (final x in const [133.0, 267.0]) {
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 243), width: 34, height: 20),
          blush);
    }
    final shown = pose.face ?? mochi.restingFace;
    _drawEyes(canvas, shown, pose);
    canvas.translate(pose.gaze.dx * .4, pose.gaze.dy * .4);
    _drawMouth(canvas, shown, pose);
    canvas.restore();
  }

  Paint _line([double width = 6.5]) => Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = width;

  void _drawEyes(Canvas canvas, MochiFace face, MochiPose pose) {
    void curve(double x, double from, double lift) => canvas.drawPath(
        Path()
          ..moveTo(x - 14, _eyes + from)
          ..quadraticBezierTo(x, _eyes - lift, x + 14, _eyes + from),
        _line());

    for (final x in const [_left, _right]) {
      switch (face) {
        case MochiFace.happy:
          curve(x, 5, 14);
        case MochiFace.proud:
          curve(x, 4, 11.2);
        case MochiFace.sleepy || MochiFace.zen:
          curve(x, 0, -11);
        default:
          if (pose.open < .25) {
            curve(x, 0, -9);
          } else {
            _eye(
                canvas,
                Offset(x, _eyes) + pose.gaze,
                pose.open,
                switch (face) {
                  MochiFace.pumped || MochiFace.fierce => 1.08,
                  MochiFace.wow || MochiFace.bright => 1.15,
                  _ => 1,
                });
          }
      }
    }
    if (face == MochiFace.pumped || face == MochiFace.fierce) {
      canvas.drawLine(const Offset(_left - 13, 195),
          const Offset(_left + 9, 200), _line(6));
      canvas.drawLine(const Offset(_right + 13, 195),
          const Offset(_right - 9, 200), _line(6));
    }
  }

  void _eye(Canvas canvas, Offset c, double open, double k) {
    canvas.drawOval(
        Rect.fromCenter(center: c, width: 24 * k, height: 31 * k * open),
        Paint()..color = _ink);
    canvas.drawCircle(c + Offset(-3.6 * k, -6 * k * open), 5 * k * open,
        Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(c + Offset(4 * k, 6 * k * open), 2.3 * k,
        Paint()..color = const Color(0xD9FFFFFF));
  }

  void _drawMouth(Canvas canvas, MochiFace face, MochiPose pose) {
    if (pose.talking || face == MochiFace.happy || face == MochiFace.pumped) {
      final pumped = face == MochiFace.pumped;
      return _grin(canvas, pumped ? 17 : 15, pumped ? 21 : 20);
    }
    switch (face) {
      case MochiFace.sleepy:
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(200, 240), width: 11, height: 13),
            Paint()..color = _ink);
      case MochiFace.wow:
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(200, 243), width: 16, height: 20),
            Paint()..color = _ink);
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(200, 248), width: 10, height: 8),
            Paint()..color = _tongue);
      case MochiFace.proud || MochiFace.fierce:
        canvas.drawPath(
            Path()
              ..moveTo(188, 238)
              ..quadraticBezierTo(202, 248, 214, 234),
            _line(5.5));
      default:
        canvas.drawPath(
            Path()
              ..moveTo(186, 235)
              ..quadraticBezierTo(193, 245, 200, 236)
              ..quadraticBezierTo(207, 245, 214, 235),
            _line(5));
    }
  }

  void _grin(Canvas canvas, double w, double h) {
    final mouth = Path()
      ..moveTo(200 - w, 233)
      ..quadraticBezierTo(200, 227, 200 + w, 233)
      ..quadraticBezierTo(200 + w * .8, 233 + h, 200, 233 + h)
      ..quadraticBezierTo(200 - w * .8, 233 + h, 200 - w, 233)
      ..close();
    canvas.drawPath(mouth, Paint()..color = _ink);
    canvas.save();
    canvas.clipPath(mouth);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(200, 236 + h), width: w * 1.44, height: h * 1.1),
        Paint()..color = _tongue);
    canvas.restore();
  }
}

/// The place an outfit belongs to: bubbles for the shark, a ring for the
/// boxer. Drawn over the outfit's own colour.
abstract final class MochiScene {
  static final _cache = <String, List<_Step>>{};

  /// [tall] is the full-screen version.
  static void paint(Canvas canvas, Size size, String outfit,
      {bool tall = false}) {
    final key = '${tall ? 'tall' : 'scene'}/$outfit';
    final source = mochiDrawings[key];
    if (source == null) return;
    final steps = _cache[key] ??=
        MochiDrawing._read(jsonDecode(source) as List, MochiFlavour.peach);
    final box = Size(393, tall ? 852 : 462);
    // Covers the whole area, cropping the longer side evenly.
    final scale = math.max(size.width / box.width, size.height / box.height);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate((size.width - box.width * scale) / 2,
        (size.height - box.height * scale) / 2);
    canvas.scale(scale);
    final mochi = MochiDrawing.of(MochiDrawing.bare, MochiFlavour.peach);
    for (final s in steps) {
      s.paint(canvas, mochi, const MochiPose());
    }
    canvas.restore();
  }
}

/// [MochiScene] as a widget. Fills its parent.
class MochiSceneView extends StatelessWidget {
  final String outfit;
  final bool tall;
  const MochiSceneView({super.key, required this.outfit, this.tall = false});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, box) => _Baked(
          id: ('scene', outfit, tall),
          size: box.biggest,
          paint: (canvas, size) =>
              MochiScene.paint(canvas, size, outfit, tall: tall)));
}

/// Mochi standing still in an outfit, for shop tiles, rows and the button
/// beside the tab bar.
class MochiStill extends StatelessWidget {
  final String outfit;
  final MochiFlavour flavour;
  final double width;

  /// Another face than the outfit's own.
  final MochiFace? face;
  const MochiStill(
      {super.key,
      required this.outfit,
      required this.flavour,
      required this.width,
      this.face});

  @override
  Widget build(BuildContext context) => _Baked(
      id: ('still', outfit, flavour, face),
      size: Size(width, width / MochiDrawing.size.aspectRatio),
      paint: (canvas, size) {
        canvas.scale(size.width / MochiDrawing.size.width);
        MochiDrawing.of(outfit, flavour).paint(canvas, MochiPose(face: face));
      });
}

/// Paints once into a picture, so lists scroll and Mochi breathes in front
/// without redrawing every fold of cloth and every cloud.
class _Baked extends StatefulWidget {
  /// What [paint] draws; a new value draws again.
  final Object id;
  final Size size;
  final void Function(Canvas canvas, Size size) paint;
  const _Baked({required this.id, required this.size, required this.paint});

  @override
  State<_Baked> createState() => _BakedState();
}

class _BakedState extends State<_Baked> {
  ui.Image? _image;
  Object? _wanted;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _render();
  }

  @override
  void didUpdateWidget(_Baked oldWidget) {
    super.didUpdateWidget(oldWidget);
    _render();
  }

  Future<void> _render() async {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final wanted = (widget.id, widget.size, ratio);
    if (wanted == _wanted || widget.size.isEmpty) return;
    _wanted = wanted;
    _image?.dispose();
    _image = null;
    final recorder = ui.PictureRecorder();
    widget.paint(Canvas(recorder)..scale(ratio), widget.size);
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage((widget.size.width * ratio).ceil(),
          (widget.size.height * ratio).ceil());
      if (!mounted || wanted != _wanted) return image.dispose();
      setState(() => _image = image);
    } catch (_) {
      // The vector drawing stays on screen.
    } finally {
      picture.dispose();
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox.fromSize(
          size: widget.size,
          child: _image != null
              ? RawImage(
                  image: _image,
                  scale: MediaQuery.devicePixelRatioOf(context),
                  fit: BoxFit.none,
                  alignment: Alignment.topLeft)
              : RepaintBoundary(
                  child: CustomPaint(
                      painter: _BakedPainter(widget.id, widget.paint)))));
}

class _BakedPainter extends CustomPainter {
  final Object id;
  final void Function(Canvas canvas, Size size) draw;
  const _BakedPainter(this.id, this.draw);

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);

  @override
  bool shouldRepaint(_BakedPainter old) => old.id != id;
}
