import 'package:material_ui/material_ui.dart';

/// Robô do assistente de estudos. O desenho é fixo de propósito:
/// uma animação contínua impediria os testes de estabilizar a tela.
class StudyRobot extends StatelessWidget {
  const StudyRobot({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(size, size * 1.18),
        painter: _StudyRobotPainter(
          face: dark ? const Color(0xFFFFF4EA) : const Color(0xFFFFFCF6),
          body: dark ? const Color(0xFF8E4A58) : colors.primary,
          gold: colors.tertiary,
          eye: const Color(0xFF3A2428),
          book: dark ? const Color(0xFFE8C48B) : const Color(0xFFF1E2C8),
        ),
      ),
    );
  }
}

class _StudyRobotPainter extends CustomPainter {
  const _StudyRobotPainter({
    required this.face,
    required this.body,
    required this.gold,
    required this.eye,
    required this.book,
  });

  final Color face;
  final Color body;
  final Color gold;
  final Color eye;
  final Color book;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    double x(double fraction) => w * fraction;
    double y(double fraction) => h * fraction;

    final stem = Paint()
      ..color = gold
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x(0.5), y(0.15)), Offset(x(0.5), y(0.07)), stem);
    canvas.drawCircle(
      Offset(x(0.5), y(0.055)),
      w * 0.075,
      Paint()..color = gold,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x(0.2), y(0.56), x(0.6), y(0.38)),
        Radius.circular(w * 0.18),
      ),
      Paint()..color = body,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x(0.36), y(0.68), x(0.28), y(0.16)),
        Radius.circular(w * 0.04),
      ),
      Paint()..color = book,
    );
    canvas.drawLine(
      Offset(x(0.5), y(0.69)),
      Offset(x(0.5), y(0.83)),
      Paint()
        ..color = body
        ..strokeWidth = w * 0.02,
    );

    final head = RRect.fromRectAndRadius(
      Rect.fromLTWH(x(0.12), y(0.14), x(0.76), y(0.46)),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(head, Paint()..color = face);
    canvas.drawRRect(
      head,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035,
    );

    canvas.drawCircle(
      Offset(x(0.36), y(0.35)),
      w * 0.075,
      Paint()..color = eye,
    );
    canvas.drawCircle(
      Offset(x(0.64), y(0.35)),
      w * 0.075,
      Paint()..color = eye,
    );
    final shine = Paint()..color = const Color(0xFFFFFCF6);
    canvas.drawCircle(Offset(x(0.385), y(0.33)), w * 0.025, shine);
    canvas.drawCircle(Offset(x(0.665), y(0.33)), w * 0.025, shine);

    final smile = Path()
      ..moveTo(x(0.38), y(0.48))
      ..quadraticBezierTo(x(0.5), y(0.56), x(0.62), y(0.48));
    canvas.drawPath(
      smile,
      Paint()
        ..color = eye
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.032
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _StudyRobotPainter oldDelegate) {
    return face != oldDelegate.face ||
        body != oldDelegate.body ||
        gold != oldDelegate.gold ||
        eye != oldDelegate.eye ||
        book != oldDelegate.book;
  }
}

/// Atalho fixo no canto da tela. O rótulo deixa claro que o robô é o assistente.
class StudyAssistantButton extends StatelessWidget {
  const StudyAssistantButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // O InkWell fornece o toque e o foco; só o desenho e o texto dele ficam
    // fora da leitura, para o nome não ser repetido.
    return Semantics(
      container: true,
      button: true,
      label: 'Assistente de estudos',
      child: Material(
        color: colors.surfaceContainerLow,
        elevation: 4,
        shadowColor: colors.shadow.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(28),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56, maxWidth: 210),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: colors.tertiary, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const StudyRobot(size: 42),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Assistente',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                                color: colors.onSurface,
                              ),
                            ),
                            Text(
                              'de estudos',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                height: 1.1,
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
