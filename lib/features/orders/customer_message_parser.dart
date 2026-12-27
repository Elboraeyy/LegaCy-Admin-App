import 'package:admin_app/core/constants/egypt_locations.dart';

class ParsedCustomerMessage {
  final String rawText;
  final String? name;
  final String? phone;
  final String? alternativePhone;
  final String? email;
  final String? governorate;
  final String? city;
  final String? address;
  final String? notes;

  const ParsedCustomerMessage({
    required this.rawText,
    this.name,
    this.phone,
    this.alternativePhone,
    this.email,
    this.governorate,
    this.city,
    this.address,
    this.notes,
  });

  int get filledCount {
    var count = 0;
    if (_hasText(name)) count++;
    if (_hasText(phone)) count++;
    if (_hasText(alternativePhone)) count++;
    if (_hasText(email)) count++;
    if (_hasText(governorate)) count++;
    if (_hasText(city)) count++;
    if (_hasText(address)) count++;
    if (_hasText(notes)) count++;
    return count;
  }

  /// True when the clipboard text strongly resembles a customer order message
  /// (prevents showing auto-fill prompts for random copied URLs or words).
  bool get isLikelyCustomerMessage {
    final hasPhone = _hasText(phone);
    final hasName = _hasText(name);
    final hasLocation =
        _hasText(governorate) || _hasText(city) || _hasText(address);

    if (hasPhone && (hasName || hasLocation)) return true;
    if (filledCount >= 3) return true;
    return false;
  }

  bool get hasAnyData => filledCount > 0;

  List<String> get previewItems {
    final items = <String>[];
    if (_hasText(name)) items.add(name!);
    if (_hasText(phone)) items.add(phone!);
    if (_hasText(alternativePhone)) items.add(alternativePhone!);
    final loc = [
      if (_hasText(city)) city!,
      if (_hasText(governorate)) governorate!,
    ].join(', ');
    if (loc.isNotEmpty) items.add(loc);
    if (_hasText(address)) items.add(address!);
    if (_hasText(email)) items.add(email!);
    if (_hasText(notes)) items.add('Note: ${notes!}');
    return items;
  }

  static bool _hasText(String? value) =>
      value != null && value.trim().isNotEmpty;
}

class CustomerMessageParser {
  CustomerMessageParser._();

  static const Map<String, String> _easternDigits = {
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
  };

  static final RegExp _emailRegex = RegExp(
    r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}',
  );

  // Matches Egyptian mobile numbers: 010/011/012/015 with optional +20 / 0020 / 20
  // and optional separators (spaces, dashes, dots, parens).
  static final RegExp _egyptPhoneRegex = RegExp(
    r'(?<!\d)(?:(?:\+|00)?20[\s\-.()]*)?0?1[0125](?:[\s\-.()]*\d){8}(?!\d)',
  );

  static final RegExp _genericPhoneRegex = RegExp(
    r'(?<!\d)\+?\d(?:[\s\-.()]*\d){7,14}(?!\d)',
  );

  static final RegExp _addressKeywordsRegex = RegExp(
    r'(?:شارع|\bش\b|ش\.|عمارة|عماره|برج|عقار|دور|الدور|شقة|شقه|بجوار|جنب|امام|خلف|ميدان|طريق|كومباوند|كمبوند|مول|بوابة|بوابه|محور|حي|الحي|قطعة|قطعه|فيلا|بلوك|مجاوره|مجاورة|التجمع|الرحاب|مدينتي|مدينتى|ستريت|\bst\b|\bst\.|\bstreet\b|\bave\b|\bavenue\b|\bapt\b|\bapartment\b|\bfloor\b|\bbuilding\b|\bbld\b|\bcompound\b|\bvilla\b|\bflat\b|\bblock\b|\bnext to\b|\bnear\b|\bin front\b)',
    caseSensitive: false,
  );

  static final Map<String, List<String>> _labelAliases = {
    'altPhone': [
      'رقم تاني',
      'رقم ثاني',
      'رقم تانى',
      'رقم ثانى',
      'رقم اخر',
      'رقم آخر',
      'رقم بديل',
      'رقم اضافي',
      'رقم إضافي',
      'تليفون تاني',
      'تليفون ثاني',
      'تليفون اخر',
      'تليفون بديل',
      'موبايل تاني',
      'موبايل ثاني',
      'موبايل اخر',
      'موبايل بديل',
      'هاتف بديل',
      'هاتف اخر',
      'phone 2',
      'phone2',
      'second phone',
      'secondary phone',
      'alternative phone',
      'alt phone',
      'alt. phone',
      'alt',
      'other phone',
      'backup phone',
      'mobile 2',
      'mobile2',
    ],
    'phone': [
      'رقم التليفون',
      'رقم الموبايل',
      'رقم الهاتف',
      'رقم التواصل',
      'رقم الواتس اب',
      'رقم الواتساب',
      'رقم الواتس',
      'تليفون',
      'التليفون',
      'تلفون',
      'موبايل',
      'الموبايل',
      'هاتف',
      'الهاتف',
      'فون',
      'الفون',
      'واتساب',
      'واتس اب',
      'واتس',
      'الرقم',
      'رقم',
      'رقم 1',
      'phone number',
      'phone 1',
      'phone1',
      'phone',
      'mobile number',
      'mobile',
      'tel',
      'telephone',
      'whatsapp',
      'wa',
      'contact',
      'number',
    ],
    'name': [
      'الاسم بالكامل',
      'الاسم الكامل',
      'اسم العميل',
      'اسم المستلم',
      'اسمك',
      'الاسم',
      'الإسم',
      'اسم',
      'إسم',
      'المستلم',
      'العميل',
      'full name',
      'customer name',
      'recipient name',
      'recipient',
      'client name',
      'client',
      'customer',
      'name',
    ],
    'email': [
      'البريد الالكتروني',
      'البريد الإلكتروني',
      'الايميل',
      'الإيميل',
      'ايميل',
      'إيميل',
      'بريد',
      'e-mail',
      'email',
      'mail',
    ],
    'governorate': [
      'المحافظة',
      'المحافظه',
      'محافظة',
      'محافظه',
      'governorate',
      'gov',
      'province',
      'state',
    ],
    'city': [
      'المنطقة',
      'المنطقه',
      'منطقة',
      'منطقه',
      'المدينة',
      'المدينه',
      'مدينة',
      'مدينه',
      'الحي',
      'حي',
      'المركز',
      'مركز',
      'district',
      'area',
      'city',
      'town',
      'zone',
    ],
    'address': [
      'العنوان بالتفصيل',
      'عنوان بالتفصيل',
      'العنوان التفصيلي',
      'عنوان التفصيلي',
      'عنوان التوصيل',
      'عنوان الشحن',
      'العنوان',
      'عنوان',
      'اللوكيشن',
      'لوكيشن',
      'shipping address',
      'delivery address',
      'detailed address',
      'full address',
      'address',
      'location',
      'street',
    ],
    'notes': [
      'تفاصيل اضافية',
      'تفاصيل إضافية',
      'ميعاد التوصيل',
      'وقت التوصيل',
      'ملاحظات التوصيل',
      'الملاحظات',
      'ملاحظات',
      'ملاحظة',
      'ملاحظه',
      'ملحوظة',
      'ملحوظه',
      'تعليق',
      'order notes',
      'customer notes',
      'delivery notes',
      'notes',
      'note',
      'comments',
      'comment',
      'remarks',
      'remark',
    ],
  };

  // Extra aliases mapping normalized Arabic/English phrases to exact `egyptLocations` `.en` names.
  static final Map<String, String> _govAliases = {
    'القاهره': 'Cairo',
    'قاهره': 'Cairo',
    'القاهرة': 'Cairo',
    'قاهرة': 'Cairo',
    'مصر الجديده': 'Cairo',
    'التجمع': 'Cairo',
    'cairo': 'Cairo',
    'new cairo': 'Cairo',
    'الجيزه': 'Giza',
    'جيزه': 'Giza',
    'اكتوبر': 'Giza',
    '6 اكتوبر': 'Giza',
    'السادس من اكتوبر': 'Giza',
    'الشيخ زايد': 'Giza',
    'زايد': 'Giza',
    'giza': 'Giza',
    'الاسكندريه': 'Alexandria',
    'اسكندريه': 'Alexandria',
    'إسكندريه': 'Alexandria',
    'alexandria': 'Alexandria',
    'alex': 'Alexandria',
    'البحيره': 'Al Beheira',
    'بحيره': 'Al Beheira',
    'beheira': 'Al Beheira',
    'behira': 'Al Beheira',
    'الدقهليه': 'Al Daqahliya',
    'دقهليه': 'Al Daqahliya',
    'dakahlia': 'Al Daqahliya',
    'daqahliya': 'Al Daqahliya',
    'daqahlia': 'Al Daqahliya',
    'mansoura': 'Al Daqahliya',
    'الفيوم': 'Al Fayoum',
    'فيوم': 'Al Fayoum',
    'fayoum': 'Al Fayoum',
    'faiyum': 'Al Fayoum',
    'الغربيه': 'Al Gharbia',
    'غربيه': 'Al Gharbia',
    'gharbia': 'Al Gharbia',
    'gharbeya': 'Al Gharbia',
    'المنيا': 'Al Meniya',
    'منيا': 'Al Meniya',
    'minya': 'Al Meniya',
    'meniya': 'Al Meniya',
    'menia': 'Al Meniya',
    'المنوفيه': 'Al Monufia',
    'منوفيه': 'Al Monufia',
    'monufia': 'Al Monufia',
    'menofia': 'Al Monufia',
    'menoufia': 'Al Monufia',
    'الشرقيه': 'Al Sharqia',
    'شرقيه': 'Al Sharqia',
    'sharqia': 'Al Sharqia',
    'sharkia': 'Al Sharqia',
    'sharkeya': 'Al Sharqia',
    'اسوان': 'Aswan',
    'aswan': 'Aswan',
    'اسيوط': 'Asyut',
    'asyut': 'Asyut',
    'assiut': 'Asyut',
    'assuit': 'Asyut',
    'بني سويف': 'Bani Souaif',
    'بنى سويف': 'Bani Souaif',
    'beni suef': 'Bani Souaif',
    'bani souaif': 'Bani Souaif',
    'دمياط': 'Damietta',
    'damietta': 'Damietta',
    'domyat': 'Damietta',
    'الاسماعيليه': 'Ismailia',
    'اسماعيليه': 'Ismailia',
    'ismailia': 'Ismailia',
    'كفر الشيخ': 'Kafr El Sheikh',
    'kafr el sheikh': 'Kafr El Sheikh',
    'kafr elsheikh': 'Kafr El Sheikh',
    'الاقصر': 'Luxor',
    'اقصر': 'Luxor',
    'luxor': 'Luxor',
    'مطروح': 'Matrooh',
    'مرسي مطروح': 'Matrooh',
    'matrouh': 'Matrooh',
    'matrooh': 'Matrooh',
    'marsa matrouh': 'Matrooh',
    'الوادي الجديد': 'New Valley',
    'وادي جديد': 'New Valley',
    'new valley': 'New Valley',
    'بورسعيد': 'Port Said',
    'بور سعيد': 'Port Said',
    'port said': 'Port Said',
    'portsaid': 'Port Said',
    'القليوبيه': 'Qalyubia',
    'قليوبيه': 'Qalyubia',
    'qalyubia': 'Qalyubia',
    'qaliubiya': 'Qalyubia',
    'qalyoubia': 'Qalyubia',
    'قنا': 'Qena',
    'qena': 'Qena',
    'البحر الاحمر': 'Red Sea',
    'بحر احمر': 'Red Sea',
    'red sea': 'Red Sea',
    'سوهاج': 'Sohag',
    'sohag': 'Sohag',
    'السويس': 'Suez',
    'سويس': 'Suez',
    'suez': 'Suez',
    'شمال سيناء': 'North Sinai',
    'north sinai': 'North Sinai',
    'جنوب سيناء': 'South Sinai',
    'south sinai': 'South Sinai',
  };

  // Extra aliases for common Egyptian areas whose spelling differs from `egyptLocations`.
  static const Map<String, ({String gov, String city})> _cityAliases = {
    'مدينه نصر': (gov: 'Cairo', city: 'Nasr City'),
    'مدينة نصر': (gov: 'Cairo', city: 'Nasr City'),
    'nasr city': (gov: 'Cairo', city: 'Nasr City'),
    'التجمع الخامس': (gov: 'Cairo', city: '5th Settlement'),
    'تجمع خامس': (gov: 'Cairo', city: '5th Settlement'),
    'التجمع': (gov: 'Cairo', city: '5th Settlement'),
    '5th settlement': (gov: 'Cairo', city: '5th Settlement'),
    'fifth settlement': (gov: 'Cairo', city: '5th Settlement'),
    'التجمع الاول': (gov: 'Cairo', city: '1st Settlement'),
    'التجمع الثالث': (gov: 'Cairo', city: '3rd Settlement'),
    'مصر الجديده': (gov: 'Cairo', city: 'Heliopolis'),
    'هليوبوليس': (gov: 'Cairo', city: 'Heliopolis'),
    'شيراتون': (gov: 'Cairo', city: 'Masaken Sheraton'),
    'القاهره الجديده': (gov: 'Cairo', city: 'New Cairo'),
    'مدينتي': (gov: 'Cairo', city: 'Madinty'),
    'الرحاب': (gov: 'Cairo', city: 'Al Rehab'),
    'الشروق': (gov: 'Cairo', city: 'El Shorouk'),
    'مدينه بدر': (gov: 'Cairo', city: 'Badr City'),
    'بدر': (gov: 'Cairo', city: 'Badr City'),
    'وسط البلد': (gov: 'Cairo', city: 'Down Town'),
    'downtown': (gov: 'Cairo', city: 'Down Town'),
    'الزقازيق': (gov: 'Al Sharqia', city: 'Zakazik'),
    'زقازيق': (gov: 'Al Sharqia', city: 'Zakazik'),
    'zagazig': (gov: 'Al Sharqia', city: 'Zakazik'),
    'العاشر من رمضان': (gov: 'Al Sharqia', city: '10th of Ramdan City'),
    'العاشر': (gov: 'Al Sharqia', city: '10th of Ramdan City'),
    '10th of ramadan': (gov: 'Al Sharqia', city: '10th of Ramdan City'),
    'بلبيس': (gov: 'Al Sharqia', city: 'Belbes'),
    '6 اكتوبر': (gov: 'Giza', city: '6th of October'),
    'السادس من اكتوبر': (gov: 'Giza', city: '6th of October'),
    'اكتوبر': (gov: 'Giza', city: '6th of October'),
    'october': (gov: 'Giza', city: '6th of October'),
    '6 october': (gov: 'Giza', city: '6th of October'),
    'زايد': (gov: 'Giza', city: 'Sheikh Zayed'),
    'الشيخ زايد': (gov: 'Giza', city: 'Sheikh Zayed'),
    'zayed': (gov: 'Giza', city: 'Sheikh Zayed'),
    'حدائق الاهرام': (gov: 'Giza', city: 'Hadayeq El Ahram'),
    'هدايق الاهرام': (gov: 'Giza', city: 'Hadayeq El Ahram'),
    'mohandeseen': (gov: 'Giza', city: 'Mohandessin'),
    'shobra': (gov: 'Cairo', city: 'Shubra'),
    'شبرا الخيمه': (gov: 'Qalyubia', city: 'Shoubra Alkhema'),
    'العبور': (gov: 'Qalyubia', city: 'El Oboor'),
    'obour': (gov: 'Qalyubia', city: 'El Oboor'),
    'المحله': (gov: 'Al Gharbia', city: 'Al Mahala Al Kobra'),
    'المحله الكبري': (gov: 'Al Gharbia', city: 'Al Mahala Al Kobra'),
    'mahalla': (gov: 'Al Gharbia', city: 'Al Mahala Al Kobra'),
    'شبين الكوم': (gov: 'Al Monufia', city: 'Shebin El Koom'),
    'مدينة السادات': (gov: 'Al Monufia', city: 'Sadat City'),
    'السادات': (gov: 'Al Monufia', city: 'Sadat City'),
    'العين السخنه': (gov: 'Suez', city: 'Ain Al Sukhna'),
    'السخنه': (gov: 'Suez', city: 'Ain Al Sukhna'),
    'سخنه': (gov: 'Suez', city: 'Ain Al Sukhna'),
    'sokhna': (gov: 'Suez', city: 'Ain Al Sukhna'),
    'شرم الشيخ': (gov: 'South Sinai', city: 'Sharm Al Sheikh'),
    'شرم': (gov: 'South Sinai', city: 'Sharm Al Sheikh'),
    'sharm': (gov: 'South Sinai', city: 'Sharm Al Sheikh'),
    'sharm el sheikh': (gov: 'South Sinai', city: 'Sharm Al Sheikh'),
    'الجونه': (gov: 'Red Sea', city: 'Gouna'),
    'el gouna': (gov: 'Red Sea', city: 'Gouna'),
    'الغردقه': (gov: 'Red Sea', city: 'Hurghada'),
    'مرسي مطروح': (gov: 'Matrooh', city: 'Marsa Matrooh'),
    'المهندسين': (gov: 'Giza', city: 'Mohandessin'),
    'الدقي': (gov: 'Giza', city: 'Dokki'),
  };

  static String _toWesternDigits(String input) {
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      buffer.write(_easternDigits[ch] ?? ch);
    }
    return buffer.toString();
  }

  static String _normalizeForMatch(String input) {
    var s = _toWesternDigits(input).toLowerCase();
    // Remove Arabic diacritics & tatweel
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
    // Unify Arabic letter variants
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    // Normalize punctuation and spaces
    s = s.replaceAll(RegExp(r'[^\w\u0600-\u06FF\s]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  static String _normalizeEgyptianPhone(String raw) {
    var digits = _toWesternDigits(raw).replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0020')) {
      digits = digits.substring(4);
    } else if (digits.startsWith('20') && digits.length >= 12) {
      digits = digits.substring(2);
    }
    if (digits.length == 10 && RegExp(r'^1[0125]').hasMatch(digits)) {
      digits = '0$digits';
    }
    return digits;
  }

  static String _cleanValue(String value) {
    return value
        .trim()
        .replaceAll(RegExp(r'^[\s:：\-–—=•*،,|/\\]+'), '')
        .replaceAll(RegExp(r'[\s:：\-–—=•*،,|/\\]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static ({String key, String value, bool labelOnly})? _matchLabeledLine(
    String rawLine,
  ) {
    var line = rawLine.trim();
    if (line.isEmpty) return null;

    // Strip leading bullet marks or emojis before checking label
    line = line.replaceFirst(
      RegExp(r'^[\u200E\u200F•*\-–—\d.)\s]*[^\w\u0600-\u06FF]*'),
      '',
    ).trim();
    if (line.isEmpty) return null;

    final normalizedLine = _normalizeForMatch(line);
    if (normalizedLine.isEmpty) return null;

    // Collect candidates sorted by longest label first so "رقم تاني" wins over "رقم".
    final candidates = <({String key, String alias})>[];
    _labelAliases.forEach((key, aliases) {
      for (final alias in aliases) {
        candidates.add((key: key, alias: alias));
      }
    });
    candidates.sort((a, b) => b.alias.length.compareTo(a.alias.length));

    for (final c in candidates) {
      final normAlias = _normalizeForMatch(c.alias);
      if (normalizedLine == normAlias) {
        return (key: c.key, value: '', labelOnly: true);
      }

      // Check raw line with explicit separator after alias (handles Arabic/English)
      final escapedAlias = RegExp.escape(c.alias);
      final sepPattern = RegExp(
        '^$escapedAlias\\s*[:：\\-–—=]\\s*(.*)\$',
        caseSensitive: false,
      );
      final sepMatch = sepPattern.firstMatch(line);
      if (sepMatch != null) {
        return (
          key: c.key,
          value: (sepMatch.group(1) ?? '').trim(),
          labelOnly: (sepMatch.group(1) ?? '').trim().isEmpty,
        );
      }

      // Also check normalized-prefix match with explicit separator in raw line
      final colonIdx = line.indexOf(RegExp(r'[:：]'));
      if (colonIdx > 0 && colonIdx <= 28) {
        final leftRaw = line.substring(0, colonIdx).trim();
        final rightRaw = line.substring(colonIdx + 1).trim();
        if (_normalizeForMatch(leftRaw) == normAlias) {
          return (
            key: c.key,
            value: rightRaw,
            labelOnly: rightRaw.isEmpty,
          );
        }
      }

      // Check space-separated dash/hyphen (e.g. "الاسم - احمد")
      final dashMatch = RegExp(r'^(.{2,25}?)\s+[\-–—=]\s+(.*)$').firstMatch(line);
      if (dashMatch != null) {
        final left = dashMatch.group(1)!.trim();
        final right = dashMatch.group(2)!.trim();
        if (_normalizeForMatch(left) == normAlias) {
          return (key: c.key, value: right, labelOnly: right.isEmpty);
        }
      }
    }

    return null;
  }

  static bool _containsPhrase(String normalizedText, String normalizedPhrase) {
    if (normalizedPhrase.isEmpty) return false;
    final paddedText = ' $normalizedText ';
    final paddedPhrase = ' $normalizedPhrase ';
    return paddedText.contains(paddedPhrase);
  }

  static ({String? governorate, String? city}) _matchLocationFromText(
    String text, {
    String? preferredGov,
  }) {
    final norm = _normalizeForMatch(text);
    if (norm.isEmpty) return (governorate: preferredGov, city: null);

    // Strip leading "ال" variants helper for flexible Arabic matching
    String stripAl(String s) {
      return s
          .split(' ')
          .map((w) => w.length > 3 && w.startsWith('ال') ? w.substring(2) : w)
          .join(' ');
    }

    final normStripped = stripAl(norm);

    bool matches(String phrase) {
      final np = _normalizeForMatch(phrase);
      if (np.length < 3) return false;
      if (_containsPhrase(norm, np)) return true;
      final nps = stripAl(np);
      if (nps.length >= 3 && _containsPhrase(normStripped, nps)) return true;
      return false;
    }

    String? matchedGov = preferredGov;
    String? matchedCity;
    var bestCityScore = -1;

    // 1. Check governorates first if not already set
    if (matchedGov == null) {
      var bestGovScore = -1;
      for (final gov in egyptLocations) {
        for (final variant in [gov.en, gov.ar]) {
          if (matches(variant)) {
            final score = _normalizeForMatch(variant).length;
            if (score > bestGovScore) {
              bestGovScore = score;
              matchedGov = gov.en;
            }
          }
        }
      }
      _govAliases.forEach((alias, govEn) {
        if (matches(alias)) {
          final score = _normalizeForMatch(alias).length;
          if (score > bestGovScore) {
            bestGovScore = score;
            matchedGov = govEn;
          }
        }
      });
    }

    // 2. Check city aliases (longest match wins; prefer preferred/matched gov)
    _cityAliases.forEach((alias, target) {
      if (matchedGov != null && target.gov != matchedGov) return;
      if (matches(alias)) {
        final score = _normalizeForMatch(alias).length + 2;
        if (score > bestCityScore) {
          bestCityScore = score;
          matchedCity = target.city;
          matchedGov ??= target.gov;
        }
      }
    });

    // 3. Check official `egyptLocations` cities
    final govPool = matchedGov != null
        ? egyptLocations.where((g) => g.en == matchedGov)
        : egyptLocations;

    for (final gov in govPool) {
      for (final city in gov.cities) {
        for (final variant in [city.en, city.ar]) {
          if (matches(variant)) {
            final score = _normalizeForMatch(variant).length;
            // Avoid matching a city whose name is identical to the governorate
            // unless there's no better specific city.
            final isSameAsGov =
                _normalizeForMatch(variant) == _normalizeForMatch(gov.ar) ||
                _normalizeForMatch(variant) == _normalizeForMatch(gov.en);
            final adjustedScore = isSameAsGov ? score - 1 : score;
            if (adjustedScore > bestCityScore) {
              bestCityScore = adjustedScore;
              matchedCity = city.en;
              matchedGov ??= gov.en;
            }
          }
        }
      }
    }

    return (governorate: matchedGov, city: matchedCity);
  }

  static ParsedCustomerMessage parse(String rawInput) {
    final normalizedInput = _toWesternDigits(rawInput)
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(RegExp(r'[\u200E\u200F\u202A-\u202E]'), '')
        .trim();

    if (normalizedInput.isEmpty) {
      return ParsedCustomerMessage(rawText: rawInput);
    }

    String? name;
    String? email;
    String? governorate;
    String? city;
    String? primaryPhone;
    String? altPhone;
    final addressParts = <String>[];
    final noteParts = <String>[];
    final unlabeledLines = <String>[];

    void addPhone(String rawPhone, {bool forceAlt = false}) {
      final norm = _normalizeEgyptianPhone(rawPhone);
      if (norm.length < 8) return;
      if (norm == primaryPhone || norm == altPhone) return;
      if (forceAlt) {
        if (altPhone == null) {
          altPhone = norm;
        } else {
          primaryPhone ??= norm;
        }
        return;
      }
      if (primaryPhone == null) {
        primaryPhone = norm;
      } else {
        altPhone ??= norm;
      }
    }

    // Split lines; if there is only 1 line containing clear separators like " - " or " | ",
    // also split into segments so inline messages parse cleanly.
    var rawLines = normalizedInput
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (rawLines.length == 1) {
      final single = rawLines.first;
      if (RegExp(r'\s[\-|/|،]\s|\|').hasMatch(single)) {
        final split = single
            .split(RegExp(r'\s*\|\s*|\s+[\-–—]\s+|\s*/\s*'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (split.length >= 2) {
          rawLines = split;
        }
      }
    }

    String? pendingLabel;

    for (final rawLine in rawLines) {
      final labeled = _matchLabeledLine(rawLine);

      if (labeled != null) {
        if (labeled.labelOnly) {
          pendingLabel = labeled.key;
          continue;
        }
        pendingLabel = null;
        _applyLabeledValue(
          key: labeled.key,
          value: labeled.value,
          onName: (v) => name ??= v,
          onPhone: (v, {bool forceAlt = false}) =>
              addPhone(v, forceAlt: forceAlt),
          onEmail: (v) => email ??= v,
          onGov: (v) => governorate ??= v,
          onCity: (v) => city ??= v,
          onAddress: (v) => addressParts.add(v),
          onNote: (v) => noteParts.add(v),
        );
        continue;
      }

      if (pendingLabel != null) {
        final key = pendingLabel;
        pendingLabel = null;
        _applyLabeledValue(
          key: key,
          value: rawLine,
          onName: (v) => name ??= v,
          onPhone: (v, {bool forceAlt = false}) =>
              addPhone(v, forceAlt: forceAlt),
          onEmail: (v) => email ??= v,
          onGov: (v) => governorate ??= v,
          onCity: (v) => city ??= v,
          onAddress: (v) => addressParts.add(v),
          onNote: (v) => noteParts.add(v),
        );
        continue;
      }

      unlabeledLines.add(rawLine);
    }

    // Extract emails and Egyptian phone numbers from unlabeled lines
    final remainingLines = <String>[];
    for (var line in unlabeledLines) {
      final emailMatch = _emailRegex.firstMatch(line);
      if (emailMatch != null) {
        email ??= emailMatch.group(0)?.trim();
        line = line.replaceAll(_emailRegex, ' ');
      }

      final phoneMatches = _egyptPhoneRegex.allMatches(line).toList();
      if (phoneMatches.isNotEmpty) {
        for (final m in phoneMatches) {
          addPhone(m.group(0)!);
        }
        line = line.replaceAll(_egyptPhoneRegex, ' ');
      }

      line = _cleanValue(line);
      if (line.isNotEmpty) {
        remainingLines.add(line);
      }
    }

    // Classify remaining unlabeled lines into name vs address
    for (final line in remainingLines) {
      final hasAddressKeywords = _addressKeywordsRegex.hasMatch(line);
      final hasDigits = RegExp(r'\d').hasMatch(line);
      final words = line.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      final locCheck = _matchLocationFromText(line, preferredGov: governorate);
      final looksLikeOnlyLocation =
          (locCheck.governorate != null || locCheck.city != null) &&
          words <= 4 &&
          !hasDigits;

      if (name == null &&
          !hasAddressKeywords &&
          !hasDigits &&
          !looksLikeOnlyLocation &&
          words >= 1 &&
          words <= 5 &&
          line.length <= 45) {
        name = line;
      } else {
        addressParts.add(line);
      }
    }

    final combinedAddress = _cleanValue(addressParts.join(', '));

    // Match governorate & city from explicit values + full text fallback
    if (governorate == null || city == null) {
      final locFromAddr = _matchLocationFromText(
        combinedAddress.isNotEmpty ? combinedAddress : normalizedInput,
        preferredGov: governorate,
      );
      governorate ??= locFromAddr.governorate;
      city ??= locFromAddr.city;
    }

    // Verify city belongs to selected governorate
    if (governorate != null && city != null) {
      final govObj = egyptLocations.where((g) => g.en == governorate).firstOrNull;
      if (govObj != null && !govObj.cities.any((c) => c.en == city)) {
        city = null;
      }
    }

    final finalAddress = combinedAddress.isNotEmpty ? combinedAddress : null;
    final finalNotes = noteParts
        .map(_cleanValue)
        .where((n) => n.isNotEmpty)
        .join(' - ');

    if (primaryPhone == null && altPhone != null) {
      primaryPhone = altPhone;
      altPhone = null;
    }

    return ParsedCustomerMessage(
      rawText: rawInput,
      name: name != null && _cleanValue(name!).isNotEmpty
          ? _cleanValue(name!)
          : null,
      phone: primaryPhone,
      alternativePhone: altPhone,
      email: email,
      governorate: governorate,
      city: city,
      address: finalAddress,
      notes: finalNotes.isNotEmpty ? finalNotes : null,
    );
  }

  static void _applyLabeledValue({
    required String key,
    required String value,
    required void Function(String) onName,
    required void Function(String, {bool forceAlt}) onPhone,
    required void Function(String) onEmail,
    required void Function(String) onGov,
    required void Function(String) onCity,
    required void Function(String) onAddress,
    required void Function(String) onNote,
  }) {
    final cleaned = _cleanValue(value);
    if (cleaned.isEmpty) return;

    switch (key) {
      case 'name':
        onName(cleaned);
        break;
      case 'phone':
      case 'altPhone':
        final matches = _egyptPhoneRegex.allMatches(cleaned).toList();
        if (matches.isNotEmpty) {
          for (final m in matches) {
            onPhone(m.group(0)!, forceAlt: key == 'altPhone');
          }
        } else {
          final genericMatches = _genericPhoneRegex.allMatches(cleaned).toList();
          for (final m in genericMatches) {
            onPhone(m.group(0)!, forceAlt: key == 'altPhone');
          }
        }
        break;
      case 'email':
        final match = _emailRegex.firstMatch(cleaned);
        onEmail(match?.group(0) ?? cleaned);
        break;
      case 'governorate':
        final loc = _matchLocationFromText(cleaned);
        if (loc.governorate != null) onGov(loc.governorate!);
        if (loc.city != null) onCity(loc.city!);
        // If governorate value contains extra street details, keep it in address.
        if (loc.governorate == null && _addressKeywordsRegex.hasMatch(cleaned)) {
          onAddress(cleaned);
        }
        break;
      case 'city':
        final loc = _matchLocationFromText(cleaned);
        if (loc.governorate != null) onGov(loc.governorate!);
        if (loc.city != null) onCity(loc.city!);
        if (loc.city == null ||
            _addressKeywordsRegex.hasMatch(cleaned) ||
            cleaned.length > 25) {
          onAddress(cleaned);
        }
        break;
      case 'address':
        final emailInAddr = _emailRegex.firstMatch(cleaned);
        var addrText = cleaned;
        if (emailInAddr != null) {
          onEmail(emailInAddr.group(0)!);
          addrText = addrText.replaceAll(_emailRegex, ' ');
        }
        final phonesInAddr = _egyptPhoneRegex.allMatches(addrText).toList();
        if (phonesInAddr.isNotEmpty) {
          for (final m in phonesInAddr) {
            onPhone(m.group(0)!);
          }
          addrText = addrText.replaceAll(_egyptPhoneRegex, ' ');
        }
        addrText = _cleanValue(addrText);
        if (addrText.isNotEmpty) {
          final loc = _matchLocationFromText(addrText);
          if (loc.governorate != null) onGov(loc.governorate!);
          if (loc.city != null) onCity(loc.city!);
          onAddress(addrText);
        }
        break;
      case 'notes':
        onNote(cleaned);
        break;
    }
  }
}
