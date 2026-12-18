import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme.dart';
import 'package:vinyl_client/features/collection/data/copies_repository.dart';

import '../../collection/bloc/copy_detail_bloc.dart';
import '../../collection/models/copy.dart';
import '../../collection/ui/copy_detail_screen.dart';
import '../bloc/scan_bloc.dart';

class ScanScreen extends StatelessWidget {
  const ScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ScanBloc(repository: context.read<CopiesRepository>()),
      child: const _ScanView(),
    );
  }
}

class _ScanView extends StatefulWidget {
  const _ScanView();

  @override
  State<_ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<_ScanView> {
  late final MobileScannerController _controller = MobileScannerController();
  final _manualController = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _manualController.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final bloc = context.read<ScanBloc>();
    if (bloc.state.phase == ScanPhase.submitting) return;
    bloc.add(ScanSubmitted(raw));
  }

  void _openDetail(BuildContext context, VinylCopy copy) {
    Navigator.of(context)
        .push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => CopyDetailBloc(
            repository: context.read<CopiesRepository>(),
          )..add(CopyDetailRequested(copy.id)),
          child: const CopyDetailScreen(),
        ),
      ),
    )
        .then((_) {
      if (mounted) {
        context.read<ScanBloc>().add(const ScanReset());
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сканирование')),
      body: BlocConsumer<ScanBloc, ScanState>(
        listener: (context, state) {
          // Физический отклик: попадание по штрих-коду должно ощущаться
          // руками, пока камера ещё открыта.
          if (state.phase == ScanPhase.success) {
            HapticFeedback.mediumImpact();
          }
          final failure = state.failure;
          if (failure != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(failure)));
          }
        },
        builder: (context, state) {
          if (state.phase == ScanPhase.success) {
            final copy = state.copy!;
            final release = copy.release;
            final coverUrl = release?.coverUrl;
            final tracks = release?.tracks ?? const <VinylTrack>[];
            return SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (coverUrl != null) ...[
                            Center(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  coverUrl,
                                  width: 140,
                                  height: 140,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          Row(
                            children: [
                              const Icon(Icons.check_circle,
                                  color: Colors.green),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('Копия добавлена (id ${copy.id})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text('Штрих-код: ${copy.barcode}'),
                          const SizedBox(height: 4),
                          Text(
                            release == null
                                ? 'Релиз не подтянулся'
                                : '${release.artist} — ${release.title}'
                                    '${release.year == null ? '' : ' (${release.year})'}',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          if (release != null) ...[
                            const SizedBox(height: 4),
                            Text(release.format ?? '',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                          if (tracks.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text('Трек-лист',
                                style: Theme.of(context).textTheme.titleSmall),
                            const SizedBox(height: 4),
                            for (final track in tracks)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 2),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 40,
                                      child: Text(track.position,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text('${track.title}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium),
                                    ),
                                    Text(track.duration ?? '',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _openDetail(context, copy),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Открыть копию'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.read<ScanBloc>().add(const ScanReset()),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Сканировать следующую'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    MobileScanner(
                      controller: _controller,
                      onDetect: (capture) {
                        // Камера шлёт несколько детекций одного штрих-кода
                        // подряд. Проверка фазы здесь, а не только в _submit:
                        // до того, как блок выставит submitting, успевает
                        // добавиться второй ScanSubmitted — и CRM получает
                        // два POST подряд.
                        if (state.phase != ScanPhase.idle) return;
                        final raw = capture.barcodes.firstOrNull?.rawValue;
                        if (raw == null) return;
                        _submit(raw);
                      },
                      // Показ ошибки на экране вместо молчаливой серой области:
                      // нет разрешения / камера занята / контроллер не поднялся.
                      errorBuilder: (context, error, child) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline, size: 48),
                                const SizedBox(height: 12),
                                Text(
                                  'Камера недоступна: $error',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 16),
                                OutlinedButton(
                                  onPressed: () => _controller.start(),
                                  child: const Text('Попробовать снова'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    // Рамка-прицел: видно, куда наводить штрих-код.
                    const _ScanFrame(),
                    if (state.phase == ScanPhase.submitting)
                      const Center(
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 12),
                                Text('Добавляю пластинку…'),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _manualController,
                          decoration: const InputDecoration(
                            hintText: 'Штрих-код вручную',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          onSubmitted: _submit,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        // disabled на время запроса: Enter в поле + клик
                        // по кнопке иначе дают два одинаковых POST.
                        onPressed: state.phase == ScanPhase.submitting
                            ? null
                            : () => _submit(_manualController.text),
                        child: const Text('Добавить'),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.flashlight_on_outlined),
                        tooltip: 'Фонарик',
                        onPressed: () => _controller.toggleTorch(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Углы-скобки поверх камеры: показывают область распознавания.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) {
    const corner = BorderSide(color: VinylPalette.accent, width: 3);
    Widget cornerBox({required bool top, required bool left}) => Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            border: Border(
              top: top ? corner : BorderSide.none,
              bottom: !top ? corner : BorderSide.none,
              left: left ? corner : BorderSide.none,
              right: !left ? corner : BorderSide.none,
            ),
          ),
        );

    return Center(
      child: SizedBox(
        width: 260,
        height: 200,
        child: Stack(
          children: [
            Positioned(top: 0, left: 0, child: cornerBox(top: true, left: true)),
            Positioned(
                top: 0, right: 0, child: cornerBox(top: true, left: false)),
            Positioned(
                bottom: 0, left: 0, child: cornerBox(top: false, left: true)),
            Positioned(
                bottom: 0,
                right: 0,
                child: cornerBox(top: false, left: false)),
          ],
        ),
      ),
    );
  }
}
