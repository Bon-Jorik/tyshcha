# Тыща! — счётчик очков для игры в кости «Тысяча»

Офлайн Android-приложение на Flutter (с заделом под iOS), заменяющее бумагу и ручку при игре в кости «Тысяча».

Подробная спецификация: [ТЗ счётчик очков для «Тысячи» (кости).md](ТЗ%20счётчик%20очков%20для%20«Тысячи»%20(кости).md).

## Структура проекта

- `lib/engine/` — чистый движок правил на Dart (без привязки к UI): модели, алгоритм расчёта хода, Event Sourcing (`replay`), форматирование описаний событий.
- `lib/storage/` — атомарное сохранение партии и последнего состава в локальный JSON.
- `lib/state/` — контроллер партии (Undo/Redo, автосохранение, выбор игрока, тема, удержание экрана).
- `lib/theme/` — темы корчмы: «Вечер в корчме» (тёмный дуб + латунь `#E4B35A`) и «Свиток на солнце» (тёплый пергамент).
- `lib/ui/` — экраны «Старт», «Состав», «Партия», «История», «Победа», «Правила» и встроенная цифровая клавиатура.
- `test/` — unit-тесты на все правила (включая 14 контрольных сценариев из ТЗ) и базовый widget-тест.

## Сборка APK через GitHub Actions (без установки Android Studio)

1. Создайте репозиторий на GitHub (можно приватный).
2. Выполните в папке проекта:
   ```bash
   git init
   git add .
   git commit -m "Initial scaffold for Tyshcha"
   git branch -M main
   git remote add origin <URL-вашего-репозитория>
   git push -u origin main
   ```
3. Откройте вкладку **Actions** на GitHub → выберите запуск **Build Android APK** → скачайте артефакт `tyshcha-android-apk` (`app-arm64-v8a-release.apk` для современных телефонов или универсальный `app-release.apk`).

## Локальный запуск (если установлен Flutter SDK)

```bash
flutter create --platforms=android,windows --org ru.tyshcha --project-name tyshcha .
flutter pub get
flutter test
flutter run -d windows
```
