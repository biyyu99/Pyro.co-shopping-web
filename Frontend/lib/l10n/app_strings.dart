enum AppLocale { id, en }

extension AppLocaleX on AppLocale {
  String get code => this == AppLocale.id ? 'id' : 'en';

  String tr(String idText, String enText) =>
      this == AppLocale.id ? idText : enText;
}
