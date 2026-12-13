/// Build-time config. Pass with: flutter run --dart-define=CDNA_PROXY_URL=https://... --dart-define=CDNA_APP_KEY=...
class AppConfig {
  static const proxyUrl = String.fromEnvironment('CDNA_PROXY_URL');
  static const appKey = String.fromEnvironment('CDNA_APP_KEY');

  static const freeIdeasPerDay = 5;
  static const freeExportsPerMonth = 3;
  static const freeRadarChecksPerDay = 3;

  static const monthlyProductId = 'creatordna_pro_monthly';
  static const yearlyProductId = 'creatordna_pro_yearly';
  static const productIds = {monthlyProductId, yearlyProductId};

  static const privacyUrl = 'https://github.com/creatordna/creatordna/blob/main/docs/PRIVACY.md';
  static const termsUrl = 'https://github.com/creatordna/creatordna/blob/main/docs/TERMS.md';
}
