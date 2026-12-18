import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../core/api_client.dart';
import '../data/copies_repository.dart';
import '../models/copy.dart';

abstract class CollectionEvent extends Equatable {
  const CollectionEvent();

  @override
  List<Object?> get props => [];
}

class CollectionRequested extends CollectionEvent {
  const CollectionRequested();
}

class CollectionRefreshed extends CollectionEvent {
  const CollectionRefreshed();
}

class CollectionArtistChanged extends CollectionEvent {
  const CollectionArtistChanged(this.artist);

  final String artist;

  @override
  List<Object?> get props => [artist];
}

class CollectionStatusChanged extends CollectionEvent {
  const CollectionStatusChanged(this.status);

  final String? status;

  @override
  List<Object?> get props => [status];
}

class CollectionDigitizedChanged extends CollectionEvent {
  const CollectionDigitizedChanged(this.digitized);

  final bool? digitized;

  @override
  List<Object?> get props => [digitized];
}

class CollectionShelfChanged extends CollectionEvent {
  const CollectionShelfChanged(this.shelf);

  final String? shelf;

  @override
  List<Object?> get props => [shelf];
}

class CollectionState extends Equatable {
  const CollectionState({
    this.phase = 'initial',
    this.copies = const [],
    this.filters = const CopyFilters(),
    this.isLoading = false,
    this.failure,
    this.failureCode,
  });

  /// Основной статус: initial | success | failure
  final String phase;
  final List<VinylCopy> copies;
  final CopyFilters filters;
  final bool isLoading;
  final String? failure;

  /// HTTP-статус последней ошибки. null — не удалось подключиться к CRM
  /// вообще (сеть выключена / сервер не запущен / неверный адрес).
  final int? failureCode;

  bool get hasActiveFilters => !filters.isEmpty;

  CollectionState copyWith({
    String? phase,
    List<VinylCopy>? copies,
    CopyFilters? filters,
    bool? isLoading,
    String? failure,
    int? failureCode,
    bool clearFailure = false,
  }) =>
      CollectionState(
        phase: phase ?? this.phase,
        copies: copies ?? this.copies,
        filters: filters ?? this.filters,
        isLoading: isLoading ?? this.isLoading,
        failure: clearFailure ? null : (failure ?? this.failure),
        failureCode: clearFailure ? null : (failureCode ?? this.failureCode),
      );

  @override
  List<Object?> get props =>
      [phase, copies, filters, isLoading, failure, failureCode];
}

class CollectionBloc extends Bloc<CollectionEvent, CollectionState> {
  CollectionBloc({required CopiesRepository repository})
      : _repository = repository,
        super(const CollectionState()) {
    on<CollectionRequested>((event, emit) => _load(emit, showSpinner: true));
    on<CollectionRefreshed>((event, emit) => _load(emit, showSpinner: false));
    on<CollectionArtistChanged>((event, emit) async {
      final empty = event.artist.isEmpty;
      emit(state.copyWith(
        filters: state.filters.copyWith(
          artist: empty ? null : event.artist,
          resetArtist: empty,
        ),
      ));
      await _load(emit, showSpinner: false);
    });
    on<CollectionStatusChanged>((event, emit) async {
      final empty = event.status == null || event.status!.isEmpty;
      emit(state.copyWith(
        filters: state.filters.copyWith(
          status: empty ? null : event.status,
          resetStatus: empty,
        ),
      ));
      await _load(emit, showSpinner: false);
    });
    on<CollectionDigitizedChanged>((event, emit) async {
      emit(state.copyWith(
        filters: state.filters.copyWith(
          digitized: event.digitized,
          resetDigitized: event.digitized == null,
        ),
      ));
      await _load(emit, showSpinner: false);
    });
    on<CollectionShelfChanged>((event, emit) async {
      final empty = event.shelf == null || event.shelf!.isEmpty;
      emit(state.copyWith(
        filters: state.filters.copyWith(
          shelf: empty ? null : event.shelf,
          resetShelf: empty,
        ),
      ));
      await _load(emit, showSpinner: false);
    });
  }

  final CopiesRepository _repository;

  Future<void> _load(
    Emitter<CollectionState> emit, {
    required bool showSpinner,
  }) async {
    if (showSpinner) {
      emit(state.copyWith(isLoading: true, clearFailure: true));
    }
    try {
      final copies = await _repository.list(filters: state.filters);
      emit(state.copyWith(
        phase: 'success',
        copies: copies,
        isLoading: false,
        clearFailure: true,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(
        phase: 'failure',
        isLoading: false,
        failure: e.friendly,
        failureCode: e.statusCode,
      ));
    } catch (e) {
      emit(state.copyWith(
        phase: 'failure',
        isLoading: false,
        failure: e.toString(),
      ));
    }
  }
}
