// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Финансы';

  @override
  String get navDashboard => 'Обзор';

  @override
  String get navTransactions => 'Операции';

  @override
  String get navAccounts => 'Счета';

  @override
  String get navReports => 'Отчёты';

  @override
  String get navSettings => 'Настройки';

  @override
  String get dashboardTotal => 'Общий баланс';

  @override
  String get dashboardRecent => 'Последние операции';

  @override
  String get accountsEmpty => 'Счетов пока нет. Добавьте первый.';

  @override
  String get accountsAdd => 'Добавить счёт';

  @override
  String get accountName => 'Название';

  @override
  String get accountCurrency => 'Валюта';

  @override
  String get accountInitialBalance => 'Начальный остаток';

  @override
  String get accountTypeCash => 'Наличные';

  @override
  String get accountTypeCard => 'Карта';

  @override
  String get accountTypeBank => 'Банковский счёт';

  @override
  String get accountTypeSavings => 'Сбережения';

  @override
  String get transactionsEmpty => 'Операций пока нет.';

  @override
  String get transfer => 'Перевод';

  @override
  String get reportsComingSoon =>
      'Здесь появятся графики по категориям и месяцам.';

  @override
  String get settingsBaseCurrency => 'Основная валюта';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get invalidAmount => 'Введите корректную сумму';

  @override
  String get requiredField => 'Обязательное поле';

  @override
  String get errorGeneric => 'Что-то пошло не так';

  @override
  String get transactionsAdd => 'Добавить операцию';

  @override
  String get income => 'Доход';

  @override
  String get expense => 'Расход';

  @override
  String get amount => 'Сумма';

  @override
  String get account => 'Счёт';

  @override
  String get category => 'Категория';

  @override
  String get note => 'Заметка';

  @override
  String get needAccountFirst => 'Сначала добавьте счёт';
}
