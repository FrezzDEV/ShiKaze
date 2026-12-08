import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Spinner that explains a long wait.
///
/// The parser backend runs on a free hosting plan that goes to sleep when it is
/// idle, so the first request after a pause can take up to a minute. Without a
/// hint that looks exactly like an endless load.
class LoadingWithHint extends StatefulWidget {
  const LoadingWithHint({
    super.key,
    this.hintDelay = const Duration(seconds: 8),
  });

  final Duration hintDelay;

  @override
  State<LoadingWithHint> createState() => _LoadingWithHintState();
}

class _LoadingWithHintState extends State<LoadingWithHint> {
  Timer? _timer;
  bool _showHint = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.hintDelay, () {
      if (mounted) setState(() => _showHint = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(strokeWidth: 2),
          if (_showHint) const SizedBox(height: 16),
          if (_showHint)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Загрузка идёт дольше обычного. Если сервер простаивал, ему нужно до минуты, чтобы проснуться, — загрузка продолжится сама.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF77736B)),
              ),
            ),
        ],
      ),
    );
  }
}
