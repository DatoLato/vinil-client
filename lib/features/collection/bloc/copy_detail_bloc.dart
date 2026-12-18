import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../core/api_client.dart';
import '../data/copies_repository.dart';
import '../models/copy.dart';

abstract class CopyDetailEvent extends Equatable {
  const CopyDetailEvent();

  @override
  List<Object?> get props => [];
}

class CopyDetailRequested extends CopyDetailEvent {
  const CopyDetailRequested(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

class CopyDetailUpdated extends CopyDetailEvent {
  const CopyDetailUpdated(this.fields);

  final Map<String, Object?> fields;

  @override
  List<Object?> get props => [fields];
}

class CopyDetailDeleted extends CopyDetailEvent {
  const CopyDetailDeleted(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

class CopyDetailState extends Equatable {
  const CopyDetailState({
    this.copy,
    this.isSaving = false,
    this.failure,
    this.saved = false,
    this.deleted = false,
  });

  final VinylCopy? copy;
  final bool isSaving;
  final String? failure;
  final bool saved;
  final bool deleted;

  CopyDetailState copyWith({
    VinylCopy? copy,
    bool? isSaving,
    String? failure,
    bool clearFailure = false,
    bool? saved,
    bool? deleted,
  }) =>
      CopyDetailState(
        copy: copy ?? this.copy,
        isSaving: isSaving ?? this.isSaving,
        failure: clearFailure ? null : (failure ?? this.failure),
        saved: saved ?? this.saved,
        deleted: deleted ?? this.deleted,
      );

  @override
  List<Object?> get props => [copy, isSaving, failure, saved, deleted];
}

class CopyDetailBloc extends Bloc<CopyDetailEvent, CopyDetailState> {
  CopyDetailBloc({required CopiesRepository repository})
      : _repository = repository,
        super(const CopyDetailState()) {
    on<CopyDetailRequested>((event, emit) async {
      emit(const CopyDetailState());
      try {
        final copy = await _repository.get(event.id);
        emit(CopyDetailState(copy: copy));
      } on ApiException catch (e) {
        emit(CopyDetailState(failure: e.friendly));
      } catch (e) {
        emit(CopyDetailState(failure: e.toString()));
      }
    });

    on<CopyDetailUpdated>((event, emit) async {
      final id = state.copy?.id;
      if (id == null) return;
      emit(state.copyWith(isSaving: true, clearFailure: true, saved: false));
      try {
        final copy = await _repository.update(id, event.fields);
        emit(state.copyWith(copy: copy, isSaving: false, saved: true));
      } on ApiException catch (e) {
        emit(state.copyWith(isSaving: false, failure: e.friendly, saved: false));
      } catch (e) {
        emit(state.copyWith(
          isSaving: false,
          failure: e.toString(),
          saved: false,
        ));
      }
    });

    on<CopyDetailDeleted>((event, emit) async {
      try {
        await _repository.delete(event.id);
        emit(const CopyDetailState(deleted: true));
      } on ApiException catch (e) {
        emit(state.copyWith(failure: e.friendly));
      } catch (e) {
        emit(state.copyWith(failure: e.toString()));
      }
    });
  }

  final CopiesRepository _repository;
}
