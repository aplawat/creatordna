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

  /// GoatCounter site code (the "xyz" in xyz.goatcounter.com). Empty = usage analytics off.
  static const goatCounterCode = String.fromEnvironment('CDNA_GOATCOUNTER', defaultValue: '');

  /// Google Form "Get pre-filled link" URL with the answers typed as: type, email, price, rating, message.
  /// Empty = Pro waitlist and feedback forms off.
  static const formLink = String.fromEnvironment('CDNA_FORM_LINK', defaultValue: '');

  static const proPriceOptions = ['\$2.99/month', '\$4.99/month', '\$7.99/month', "I wouldn't pay"];

  static const privacyUrl = 'https://github.com/aplawat/creatordna/blob/main/docs/PRIVACY.md';
  static const termsUrl = 'https://github.com/aplawat/creatordna/blob/main/docs/TERMS.md';
}
