import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:share_plus/share_plus.dart';

import '../../collection/models/copy.dart';
import '../data/collection_exporter.dart';

abstract class ExportEvent extends Equatable {
  const ExportEvent();

  @override
  List<Object?> get props => [];
}

class ExportRequested extends ExportEvent {
  const ExportRequested(this.copies);

  final List<VinylCopy> copies;

  @override
  List<Object?> get props => [copies];
}

enum ExportPhase { idle, running, shared, failure }

class ExportState extends Equatable {
  const ExportState({this.phase = ExportPhase.idle, this.file, this.failure});

  final ExportPhase phase;
  final File? file;
  final String? failure;

  ExportState copyWith({ExportPhase? phase, File? file, String? failure}) =>
      ExportState(
        phase: phase ?? this.phase,
        file: file ?? this.file,
        failure: failure,
      );

  @override
  List<Object?> get props => [phase, file, failure];
}

class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc({CollectionExporter? exporter})
      : _exporter = exporter ?? CollectionExporter(),
        super(const ExportState()) {
    on<ExportRequested>((event, emit) async {
      if (event.copies.isEmpty) {
        emit(const ExportState(
          phase: ExportPhase.failure,
          failure: 'Список пуст — нечего экспортировать',
        ));
        return;
      }
      emit(const ExportState(phase: ExportPhase.running));
      try {
        final file = await _exporter.exportXlsx(event.copies);
        emit(ExportState(phase: ExportPhase.shared, file: file));
        await Share.shareXFiles([XFile(file.path)]);
      } catch (e) {
        emit(ExportState(phase: ExportPhase.failure, failure: e.toString()));
      }
    });
  }

  final CollectionExporter _exporter;
}
