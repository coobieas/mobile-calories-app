// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get account => 'Счёт';

  @override
  String get accountCurrency => 'Валюта';

  @override
  String get accountDeletedOperation =>
      'Операция относится к удалённому счёту. Её можно только удалить.';

  @override
  String get accountInitialBalance => 'Начальный остаток';

  @override
  String get accountName => 'Название';

  @override
  String get accountOperations => 'Операции счёта';

  @override
  String get accountTypeBank => 'Банковский счёт';

  @override
  String get accountTypeCard => 'Карта';

  @override
  String get accountTypeCash => 'Наличные';

  @override
  String get accountTypeSavings => 'Сбережения';

  @override
  String get accountsAdd => 'Добавить счёт';

  @override
  String get accountsEmpty => 'Счетов пока нет. Добавьте первый.';

  @override
  String get addBudget => 'Добавить бюджет';

  @override
  String get addCategory => 'Добавить категорию';

  @override
  String get addSubcategory => 'Добавить подкатегорию';

  @override
  String get adjustBalance => 'Исправить остаток';

  @override
  String get adjustBalanceHint =>
      'Укажите, сколько на счёте сейчас. Начальный остаток изменится так, чтобы итог совпал; отчёты это не затронет.';

  @override
  String get allExpenses => 'Все расходы';

  @override
  String get amount => 'Сумма';

  @override
  String get appLock => 'Блокировка приложения';

  @override
  String get appLockHint => 'Отпечаток, лицо или пароль устройства';

  @override
  String get appTitle => 'Финансы';

  @override
  String get appVersion => 'Версия';

  @override
  String get archive => 'В архив';

  @override
  String get archiveAccount => 'В архив';

  @override
  String get archiveAccountMessage =>
      'Счёт скроется из списков и общего баланса. Операции останутся, счёт можно вернуть.';

  @override
  String get archiveCategory => 'Убрать категорию в архив?';

  @override
  String get archiveCategoryMessage =>
      'Она пропадёт из выбора. Прошлые операции сохранят её.';

  @override
  String get archivedAccounts => 'Архив';

  @override
  String get backupCreated => 'Резервная копия сохранена';

  @override
  String get backupExplanation =>
      'Данные хранятся только на этом телефоне. Сохраните зашифрованную копию в Файлы, iCloud Drive, Google Диск или отправьте себе, чтобы восстановить её на новом телефоне.';

  @override
  String backupLast(String date) {
    return 'Последняя копия: $date';
  }

  @override
  String get backupNever => 'Копий ещё не было';

  @override
  String get backupPasswordHint =>
      'Копия шифруется этим паролем. Без него восстановить файл невозможно.';

  @override
  String get backupPasswordTitle => 'Пароль для копии';

  @override
  String get backupReminderBody =>
      'Данные есть только на этом телефоне. Нажмите, чтобы сохранить копию.';

  @override
  String get backupReminderTitle => 'Пора сделать резервную копию';

  @override
  String get backupSubtitle => 'Копия, восстановление, экспорт CSV';

  @override
  String get backupTitle => 'Резервная копия и экспорт';

  @override
  String budgetLeft(String amount) {
    return 'Осталось $amount';
  }

  @override
  String budgetOver(String amount) {
    return 'Превышен на $amount';
  }

  @override
  String budgetUsedPercent(int percent) {
    return 'Использовано $percent%';
  }

  @override
  String get budgets => 'Бюджеты';

  @override
  String get budgetsEmpty =>
      'Бюджетов пока нет. Задайте месячный лимит на категорию или на все расходы.';

  @override
  String get cancel => 'Отмена';

  @override
  String get categories => 'Категории';

  @override
  String get category => 'Категория';

  @override
  String get clearSearch => 'Очистить';

  @override
  String colorOption(int index) {
    return 'Цвет $index';
  }

  @override
  String get createBackup => 'Создать резервную копию';

  @override
  String get csvDate => 'Дата';

  @override
  String get csvType => 'Тип';

  @override
  String get currentBalance => 'Остаток сейчас';

  @override
  String get dashboardRecent => 'Последние операции';

  @override
  String get dashboardTotal => 'Общий баланс';

  @override
  String get dashboardUpcoming => 'Ближайшие платежи';

  @override
  String get delete => 'Удалить';

  @override
  String get deleteAccount => 'Удалить счёт?';

  @override
  String get deleteAccountMessage =>
      'Счёт пропадёт из списка. Его операции останутся в истории.';

  @override
  String get deleteBudget => 'Удалить бюджет?';

  @override
  String get deleteTransaction => 'Удалить операцию?';

  @override
  String get editBudget => 'Изменить бюджет';

  @override
  String get editCategory => 'Изменить категорию';

  @override
  String get editTransaction => 'Изменить операцию';

  @override
  String get errorGeneric => 'Что-то пошло не так';

  @override
  String get everyDay => 'Каждый день';

  @override
  String get everyMonth => 'Каждый месяц';

  @override
  String get everyWeek => 'Каждую неделю';

  @override
  String get everyYear => 'Каждый год';

  @override
  String get exchangeRates => 'Курсы валют';

  @override
  String get expense => 'Расход';

  @override
  String get expensesByCategory => 'Расходы по категориям';

  @override
  String get exportCsvAll => 'Экспорт всех операций в CSV';

  @override
  String get exportCsvMonth => 'Экспорт текущего месяца в CSV';

  @override
  String get fromAccount => 'Со счёта';

  @override
  String get income => 'Доход';

  @override
  String get incomeVsExpenses => 'Доходы и расходы по месяцам';

  @override
  String get invalidAmount => 'Введите корректную сумму';

  @override
  String get language => 'Язык';

  @override
  String get languageSystem => 'Как в системе';

  @override
  String get lockAfter => 'Блокировать через';

  @override
  String get lockImmediately => 'Сразу';

  @override
  String lockMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String get lockReason => 'Разблокируйте доступ к финансам';

  @override
  String get lockTitle => 'Финансы заблокированы';

  @override
  String get lockUnlock => 'Разблокировать';

  @override
  String get lockUnsupported =>
      'Сначала включите блокировку экрана на устройстве';

  @override
  String get manualRate => 'Курс вручную на сегодня';

  @override
  String get missingRatesHint =>
      'Часть сумм не пересчитана: нет курса. Подключитесь к интернету или задайте курс вручную.';

  @override
  String get monthExpenses => 'Расходы за месяц';

  @override
  String get monthIncome => 'Доходы за месяц';

  @override
  String get monthlyLimit => 'Лимит на месяц';

  @override
  String get navAccounts => 'Счета';

  @override
  String get navDashboard => 'Обзор';

  @override
  String get navReports => 'Отчёты';

  @override
  String get navSettings => 'Настройки';

  @override
  String get navTransactions => 'Операции';

  @override
  String get needAccountFirst => 'Сначала добавьте счёт';

  @override
  String get net => 'Итог';

  @override
  String get noExpenses => 'В этом месяце расходов нет';

  @override
  String get note => 'Заметка';

  @override
  String get ok => 'ОК';

  @override
  String get password => 'Пароль';

  @override
  String get passwordMismatch => 'Пароли не совпадают';

  @override
  String get passwordRepeat => 'Повторите пароль';

  @override
  String passwordTooShort(int count) {
    return 'Не меньше $count символов';
  }

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get privacyText =>
      'Ваши финансовые данные остаются на вашем устройстве.\n\n• Счета, операции, категории и бюджеты хранятся только на этом телефоне в зашифрованной базе. Ключ шифрования хранится в iOS Keychain или Android Keystore.\n• В приложении нет регистрации, рекламы и аналитики. Ваши данные не передаются ни нам, ни третьим лицам.\n• Для пересчёта валют приложение загружает публичные курсы с frankfurter.dev. В запросе только коды валют, без ваших сумм и заметок.\n• Резервные копии и CSV создаются только по вашей команде, и вы сами выбираете, куда их сохранить. Копии шифруются вашим паролем.\n• Удаление приложения удаляет все данные на телефоне. Сохраните копию, если захотите их восстановить.\n\nВопросы: контакт указан на странице приложения в магазине.';

  @override
  String get ratesFailed => 'Не удалось обновить курсы. Проверьте интернет.';

  @override
  String ratesLastUpdated(String date) {
    return 'Обновлено $date';
  }

  @override
  String get ratesNeverUpdated => 'Курсы ещё не загружались';

  @override
  String get ratesNoForeignAccounts => 'Все счета в основной валюте.';

  @override
  String get ratesNothingToUpdate => 'Обновлять нечего';

  @override
  String get ratesSourceNote =>
      'Курсы: frankfurter.dev (справочные курсы центробанков), загружаются раз в день. Курс, заданный вручную, главнее загруженного на этот день.';

  @override
  String get ratesUpdated => 'Курсы обновлены';

  @override
  String get receivedAmount => 'Сумма зачисления';

  @override
  String get recurring => 'Регулярные платежи';

  @override
  String get recurringAdd => 'Новый регулярный платёж';

  @override
  String recurringCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Записано $count регулярных операций',
      few: 'Записаны $count регулярные операции',
      one: 'Записана $count регулярная операция',
    );
    return '$_temp0';
  }

  @override
  String get recurringDelete => 'Остановить регулярный платёж?';

  @override
  String get recurringDeleteHint => 'Уже записанные операции останутся.';

  @override
  String get recurringEdit => 'Регулярный платёж';

  @override
  String get recurringEmpty =>
      'Регулярных платежей нет. Добавьте аренду, подписки или зарплату, и они будут записываться сами.';

  @override
  String get recurringEnded => 'Завершён';

  @override
  String recurringNext(String date) {
    return 'Следующий: $date';
  }

  @override
  String get recurringRepeat => 'Повторять';

  @override
  String get recurringStart => 'Первый платёж';

  @override
  String recurringWillCreate(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сразу запишется $count платежей, первый $date',
      few: 'Сразу запишутся $count платежа, первый $date',
      one: 'Сразу запишется 1 платёж ($date)',
    );
    return '$_temp0';
  }

  @override
  String get refresh => 'Обновить';

  @override
  String get rename => 'Переименовать';

  @override
  String get repeatTransaction => 'Повторить сегодня';

  @override
  String get requiredField => 'Обязательное поле';

  @override
  String get restore => 'Восстановить';

  @override
  String get restoreBackup => 'Восстановить из копии';

  @override
  String get restoreConfirmBody =>
      'Все текущие данные на телефоне будут заменены данными из копии.';

  @override
  String get restoreConfirmTitle => 'Заменить все данные?';

  @override
  String get restoreDone => 'Данные восстановлены';

  @override
  String get restoreInvalidFile =>
      'Это не файл резервной копии, или он повреждён';

  @override
  String get restoreNewerVersion =>
      'Копия сделана более новой версией. Обновите приложение.';

  @override
  String get restoreWrongPassword => 'Неверный пароль';

  @override
  String get save => 'Сохранить';

  @override
  String get searchHint => 'Заметка, категория, счёт или сумма';

  @override
  String get searchNothing => 'Ничего не найдено';

  @override
  String get searchTransactions => 'Поиск';

  @override
  String get settingsAbout => 'О приложении';

  @override
  String get settingsBaseCurrency => 'Основная валюта';

  @override
  String get settingsData => 'Данные';

  @override
  String get settingsGeneral => 'Общие';

  @override
  String get settingsSecurity => 'Безопасность';

  @override
  String get tapToSetManualRate => 'Нажмите, чтобы задать вручную';

  @override
  String get toAccount => 'На счёт';

  @override
  String get transactionDeleted => 'Операция удалена';

  @override
  String get transactionsAdd => 'Добавить операцию';

  @override
  String get transactionsEmpty => 'Операций пока нет.';

  @override
  String get transfer => 'Перевод';

  @override
  String get unarchive => 'Вернуть';

  @override
  String get uncategorized => 'Без категории';

  @override
  String get undo => 'Отменить';

  @override
  String get welcomeBody =>
      'Выберите валюту для итогов и отчётов, затем добавьте первый счёт: карту, наличные или накопления.';

  @override
  String get welcomeTitle => 'Добро пожаловать!';
}
