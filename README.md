# vinyl_client — Flutter-клиент каталога винила

Клиент к стеку vinyl-catalog: CRM (Spring Boot, :8081) + vinyl-lookup (Go, :8080) + Postgres.
Клиент ходит только в CRM; lookup он не вызывает — релизы по баркоду CRM подтягивает сама.

## Возможности
- Сканер штрих-кодов (mobile_scanner) + ручной ввод: POST /api/v1/copies {"barcode": ...}.
- Коллекция: GET /api/v1/copies с фильтрами status / digitized / shelf и поиском по артисту
  (?artist=..., серверное частичное совпадение без учёта регистра; Discogs не дёргается).
- Детали копии: просмотр релиза и трек-листа, PATCH (status, condition_media/sleeve, shelf,
  notes, digitized, purchase_date, purchase_price), DELETE.
- Экспорт в XLSX (пакет excel) текущего отфильтрованного списка + share sheet (share_plus).

## Запуск
1. `flutter create .` — добьёт платформенные папки (android/ios и т.д.), pubspec уже готов.
2. Подними стек: `docker compose up -d --build` в репозитории vinyl-catalog.
3. `flutter run`:
   - Android-эмулятор: по умолчанию CRM = `http://10.0.2.2:8081` (localhost хоста).
   - Реальный телефон: в настройках приложения укажи адрес CRM по локальной сети,
     например `http://192.168.1.50:8081`.
4. Маппинг JSON в `lib/features/collection/models/copy.dart` сверь с фактическими DTO
   своей CRM (ожидается snake_case).

## Структура
```
lib/core/            конфиг, HTTP-клиент с ApiException, форматтеры
lib/features/
  collection/        модель Copy/Release/Track, репозиторий, CollectionBloc, список + детали
  scan/              ScanBloc + экран сканера (mobile_scanner) с ручным вводом
  export/            ExportBloc + генерация XLSX
  settings/          базовый URL CRM (SharedPreferences)
```

## Замечания
- PATCH шлёт только изменённые не-null поля (частичное обновление), snake_case.
- digitized=true CRM проставляет digitized_at сам; повторный PATCH его не трогает — так и шлём.
- Код не компилировался и не запускался (по договорённости); перед первым запуском:
  flutter pub get, при конфликтах версий пакетов поправь pubspec под свой Flutter SDK.
