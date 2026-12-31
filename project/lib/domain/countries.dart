import 'language.dart';

class Country {
  const Country(this.code, this._name, this.currency, this._currencyName, this._nameEn,
      this._currencyNameEn);
  final String code;
  final String currency;
  final String _name, _currencyName, _nameEn, _currencyNameEn;

  String get name => tr(_name, _nameEn);
  String get currencyName => tr(_currencyName, _currencyNameEn);

  /// «ريال» وحدها كما تُنطق.
  String get spokenCurrency => isEnglish
      ? _currencyNameEn.split(' ').last.toLowerCase()
      : _currencyName.split(' ').first;
}

const countries = [
  Country('SA', 'السعودية', 'SAR', 'ريال سعودي', 'Saudi Arabia', 'Saudi riyal'),
  Country('EG', 'مصر', 'EGP', 'جنيه مصري', 'Egypt', 'Egyptian pound'),
  Country('AE', 'الإمارات', 'AED', 'درهم إماراتي', 'United Arab Emirates', 'UAE dirham'),
  Country('KW', 'الكويت', 'KWD', 'دينار كويتي', 'Kuwait', 'Kuwaiti dinar'),
  Country('QA', 'قطر', 'QAR', 'ريال قطري', 'Qatar', 'Qatari riyal'),
  Country('BH', 'البحرين', 'BHD', 'دينار بحريني', 'Bahrain', 'Bahraini dinar'),
  Country('OM', 'عُمان', 'OMR', 'ريال عماني', 'Oman', 'Omani rial'),
  Country('YE', 'اليمن', 'YER', 'ريال يمني', 'Yemen', 'Yemeni rial'),
  Country('JO', 'الأردن', 'JOD', 'دينار أردني', 'Jordan', 'Jordanian dinar'),
  Country('PS', 'فلسطين', 'ILS', 'شيكل', 'Palestine', 'Shekel'),
  Country('LB', 'لبنان', 'LBP', 'ليرة لبنانية', 'Lebanon', 'Lebanese pound'),
  Country('SY', 'سوريا', 'SYP', 'ليرة سورية', 'Syria', 'Syrian pound'),
  Country('IQ', 'العراق', 'IQD', 'دينار عراقي', 'Iraq', 'Iraqi dinar'),
  Country('SD', 'السودان', 'SDG', 'جنيه سوداني', 'Sudan', 'Sudanese pound'),
  Country('LY', 'ليبيا', 'LYD', 'دينار ليبي', 'Libya', 'Libyan dinar'),
  Country('TN', 'تونس', 'TND', 'دينار تونسي', 'Tunisia', 'Tunisian dinar'),
  Country('DZ', 'الجزائر', 'DZD', 'دينار جزائري', 'Algeria', 'Algerian dinar'),
  Country('MA', 'المغرب', 'MAD', 'درهم مغربي', 'Morocco', 'Moroccan dirham'),
  Country('MR', 'موريتانيا', 'MRU', 'أوقية', 'Mauritania', 'Ouguiya'),
  Country('TR', 'تركيا', 'TRY', 'ليرة تركية', 'Türkiye', 'Turkish lira'),
  Country('GB', 'بريطانيا', 'GBP', 'جنيه إسترليني', 'United Kingdom', 'Pound sterling'),
  Country('US', 'الولايات المتحدة', 'USD', 'دولار أمريكي', 'United States', 'US dollar'),
  Country('EU', 'منطقة اليورو', 'EUR', 'يورو', 'Euro area', 'Euro'),
];

Country countryByCode(String code) => countries.firstWhere((c) => c.code == code);

String currencyName(String currency) =>
    countries.where((c) => c.currency == currency).firstOrNull?.currencyName ?? currency;
