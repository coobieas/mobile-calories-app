# Выпуск в App Store и Google Play

## Что уже готово в репозитории

- Иконки iOS и Android (`assets/icon/`, генерация: `dart run flutter_launcher_icons`).
- Подпись Android release через `android/key.properties` или секреты CI.
- Workflow `Release` (`.github/workflows/release.yml`): по тегу `v*` собирает
  подписанный AAB и iOS release-сборку без подписи.
- Политика конфиденциальности: `docs/privacy-policy.md`.
- Тексты для магазинов: `docs/store/listing.md`.
- Ответы на анкеты: `docs/store/questionnaires.md`.

## Что нужно от владельца

1. Аккаунты: Apple Developer Program (ежегодный взнос) и Google Play Console
   (разовый взнос). Проверьте актуальные цены при регистрации.
2. Название приложения и bundle id. Сейчас: «Финансы» / «Finance»,
   `com.coobieas.finance_app`. Bundle id нельзя поменять после первой
   публикации — решите до неё.
3. Контактный email в политике конфиденциальности (`[КОНТАКТ]`) и её
   публикация, например через GitHub Pages: Settings → Pages → Branch `main`,
   папка `/docs`. Ссылка будет вида
   `https://coobieas.github.io/mobile-calories-app/privacy-policy`.
4. Скриншоты (минимум: телефон 6.7"/6.9" для iOS, телефон для Android).

## Android

### Ключ загрузки (один раз)

```bash
keytool -genkey -v -keystore upload.jks -keyalg RSA -keysize 2048 \
  -validity 10000 -alias upload
```

Храните `upload.jks` и пароли в надёжном месте, не в репозитории. В Google
Play включите Play App Signing (по умолчанию): Google хранит ключ подписи
приложения, а `upload.jks` можно перевыпустить через поддержку при потере.

Локальная сборка: создайте `android/key.properties`:

```properties
storeFile=/полный/путь/upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

```bash
flutter build appbundle --release
```

### Секреты для CI (Settings → Secrets and variables → Actions)

| Секрет | Значение |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -i upload.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | пароль хранилища |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | пароль ключа |

Затем `git tag v1.0.0 && git push origin v1.0.0` — AAB появится в артефактах
запуска `Release`.

### Google Play Console

1. Создать приложение, заполнить анкеты из `docs/store/questionnaires.md`.
2. Загрузить AAB в **Закрытое тестирование**, добавить 12+ тестировщиков
   (лучше 15) и держать тест **14 дней подряд** — требование для новых личных
   аккаунтов.
3. После теста запросить доступ к продакшену и отправить на проверку.

## iOS

Подпись требует Mac с Xcode или CI с сертификатами.

**Вариант 1 — Xcode (проще для первого релиза):**

```bash
flutter build ipa --release
```

Откройте `build/ios/archive/Runner.xcarchive` в Xcode Organizer →
Distribute App → App Store Connect. Перед этим в Xcode
(`ios/Runner.xcworkspace`) выберите свою команду в Signing & Capabilities.

**Вариант 2 — CI:** Codemagic (бесплатные минуты на macOS) или fastlane
`match` + `pilot`. Потребуются App Store Connect API key и сертификаты в
секретах.

Затем TestFlight (обязательного срока теста нет) → отправка на проверку.
Заложите 1–2 недели на замечания модераторов при первом релизе.

## Перед каждым релизом

- [ ] `flutter analyze` и `flutter test` зелёные (CI).
- [ ] Ручная проверка на реальных iPhone и Android: счёт → операция → отчёт,
      перевод между валютами, блокировка, резервная копия → восстановление на
      другом устройстве.
- [ ] Обновлены версия (тег) и тексты «Что нового».

## Скриншоты для магазинов

Экраны с демо-данными (светлая и тёмная тема, 1080×2340) снимаются тестом:

```bash
flutter test screenshots_test --update-goldens
```

Картинки появятся в `screenshots_test/shots/`. Тест лежит вне `test/`, поэтому
CI его не запускает.
