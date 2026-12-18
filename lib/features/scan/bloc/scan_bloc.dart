import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:vinyl_client/core/api_client.dart';

import '../../collection/data/copies_repository.dart';
import '../../collection/models/copy.dart';

abstract class ScanEvent extends Equatable {
  const ScanEvent();

  @override
  List<Object?> get props => [];
}

class ScanSubmitted extends ScanEvent {
  const ScanSubmitted(this.barcode);

  final String barcode;

  @override
  List<Object?> get props => [barcode];
}

class ScanReset extends ScanEvent {
  const ScanReset();
}

enum ScanPhase { idle, submitting, success, failure }

class ScanState extends Equatable {
  const ScanState({
    this.phase = ScanPhase.idle,
    this.copy,
    this.barcode = '',
    this.failure,
  });

  final ScanPhase phase;
  final VinylCopy? copy;
  final String barcode;
  final String? failure;

  @override
  List<Object?> get props => [phase, copy, barcode, failure];
}

/// Нормализация как на сервере: дефисы и пробелы вырезаются.
/// 8–14 цифр валидируем локально, чтобы не гонять заведомо кривые запросы.
String normalizeBarcode(String raw) => raw.replaceAll(RegExp(r'[\s-]'), '');

bool isValidBarcode(String value) => RegExp(r'^\d{8,14}$').hasMatch(value);

class ScanBloc extends Bloc<ScanEvent, ScanState> {
  ScanBloc({required CopiesRepository repository})
      : _repository = repository,
        super(const ScanState()) {
    on<ScanSubmitted>((event, emit) async {
      final barcode = normalizeBarcode(event.barcode);
      if (!isValidBarcode(barcode)) {
        emit(ScanState(
          phase: ScanPhase.failure,
          barcode: barcode,
          failure: 'Штрих-код должен быть 8–14 цифр',
        ));
        return;
      }
      emit(ScanState(phase: ScanPhase.submitting, barcode: barcode));
      try {
        final copy = await _repository.add(barcode);
        emit(ScanState(
          phase: ScanPhase.success,
          copy: copy,
          barcode: barcode,
        ));
      } on ApiException catch (e) {
        emit(ScanState(
          phase: ScanPhase.failure,
          barcode: barcode,
          failure: e.friendly,
        ));
      } catch (e) {
        emit(ScanState(
          phase: ScanPhase.failure,
          barcode: barcode,
          failure: e.toString(),
        ));
      }
    });

    on<ScanReset>((event, emit) => emit(const ScanState()));
  }

  final CopiesRepository _repository;
}
