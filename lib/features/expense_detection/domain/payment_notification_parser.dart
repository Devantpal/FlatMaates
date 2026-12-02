import 'detected_notification_candidate.dart';

enum PaymentDirection {
  outgoing,
  incoming,
  unknown;

  String get label => switch (this) {
        PaymentDirection.outgoing => 'Debit',
        PaymentDirection.incoming => 'Credit',
        PaymentDirection.unknown => 'Unknown',
      };
}

enum SourceCategory {
  upiApp,
  bankApp,
  sms,
  ecommerce,
  messaging,
  blocked,
  unknown,
}

/// Structured, local-only extraction of payment details from a notification.
///
/// Never creates financial records automatically and never uploads raw text.
final class ParsedPaymentDetails {
  const ParsedPaymentDetails({
    required this.sourceAppName,
    required this.sourceCategory,
    required this.direction,
    required this.confidence,
    required this.confidenceScore,
    required this.isRejected,
    this.isRefund = false,
    this.bankName,
    this.amountPaise,
    this.merchantOrPayee,
    this.transactionRef,
  });

  final String sourceAppName;
  final SourceCategory sourceCategory;
  final PaymentDirection direction;
  final double confidence;
  final int confidenceScore;
  final bool isRejected;
  final bool isRefund;
  final String? bankName;
  final int? amountPaise;
  final String? merchantOrPayee;
  final String? transactionRef;

  bool get isLikelyPayment =>
      !isRejected && amountPaise != null && confidenceScore >= 60;

  bool get isDisplayableCandidate => !isRejected && confidenceScore >= 60;

  String get confidenceLabel {
    if (confidenceScore >= 80) return 'High';
    if (confidenceScore >= 60) return 'Medium';
    return 'Low';
  }

  /// Display source label preferring detected bank name for SMS alerts (e.g. `SBI`).
  String get effectiveSourceLabel => bankName ?? sourceAppName;

  /// Formats integer paise for prefilling numeric amount text inputs.
  String? get formattedInputAmount {
    final paise = amountPaise;
    if (paise == null || paise <= 0) return null;
    final rupees = paise ~/ 100;
    final rem = paise % 100;
    if (rem == 0) return '$rupees';
    return '$rupees.${rem.toString().padLeft(2, '0')}';
  }

  /// Normalized fingerprint for merging duplicate bank SMS + UPI + merchant alerts.
  String logicalFingerprint(DateTime postedAtUtc) {
    final ref = transactionRef?.trim().toUpperCase();
    if (ref != null && ref.isNotEmpty) {
      return 'ref:${direction.name}:${amountPaise ?? 0}:$ref';
    }
    final bucket = postedAtUtc.millisecondsSinceEpoch ~/ (5 * 60 * 1000);
    final entity = (merchantOrPayee ?? effectiveSourceLabel)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    return 'amt:${direction.name}:${amountPaise ?? 0}:$bucket:$entity';
  }
}

abstract final class PaymentNotificationParser {
  static const Map<String, ({String name, SourceCategory category})>
      _knownSources = {
    'com.google.android.apps.nbu.paisa.user': (
      name: 'Google Pay',
      category: SourceCategory.upiApp,
    ),
    'com.phonepe.app': (
      name: 'PhonePe',
      category: SourceCategory.upiApp,
    ),
    'net.one97.paytm': (
      name: 'Paytm',
      category: SourceCategory.upiApp,
    ),
    'in.org.npci.upiapp': (
      name: 'BHIM',
      category: SourceCategory.upiApp,
    ),
    'in.amazon.mShop.android.shopping': (
      name: 'Amazon Pay',
      category: SourceCategory.upiApp,
    ),
    'com.dreamplug.androidapp': (
      name: 'CRED',
      category: SourceCategory.upiApp,
    ),
    'com.axis.mobile': (
      name: 'Axis Mobile',
      category: SourceCategory.bankApp,
    ),
    'com.sbi.SBIFreedomPlus': (
      name: 'SBI YONO',
      category: SourceCategory.bankApp,
    ),
    'com.sbi.lotusintouch': (
      name: 'SBI YONO',
      category: SourceCategory.bankApp,
    ),
    'com.snapwork.hdfc': (
      name: 'HDFC Bank',
      category: SourceCategory.bankApp,
    ),
    'com.csam.icici.bank.imobile': (
      name: 'ICICI iMobile',
      category: SourceCategory.bankApp,
    ),
    'com.msf.kbank.mobile': (
      name: 'Kotak',
      category: SourceCategory.bankApp,
    ),
    'com.google.android.apps.messaging': (
      name: 'SMS / Messages',
      category: SourceCategory.sms,
    ),
    'com.samsung.android.messaging': (
      name: 'SMS / Messages',
      category: SourceCategory.sms,
    ),
    'com.android.mms': (
      name: 'SMS / Messages',
      category: SourceCategory.sms,
    ),
    'com.motorola.messaging': (
      name: 'SMS / Messages',
      category: SourceCategory.sms,
    ),
    'com.grofers.customerapp': (
      name: 'Blinkit',
      category: SourceCategory.ecommerce,
    ),
    'in.swiggy.android': (
      name: 'Swiggy',
      category: SourceCategory.ecommerce,
    ),
    'com.flipkart.android': (
      name: 'Flipkart',
      category: SourceCategory.ecommerce,
    ),
    'com.application.zomato': (
      name: 'Zomato',
      category: SourceCategory.ecommerce,
    ),
    'com.zepto.consumer': (
      name: 'Zepto',
      category: SourceCategory.ecommerce,
    ),
    'com.whatsapp': (
      name: 'WhatsApp',
      category: SourceCategory.messaging,
    ),
    'com.whatsapp.w4b': (
      name: 'WhatsApp Business',
      category: SourceCategory.messaging,
    ),
  };

  static const Set<String> _blockedPackages = {
    'com.truecaller',
    'com.truecaller.debug',
    'com.google.android.dialer',
    'com.android.dialer',
    'com.android.systemui',
    'com.google.android.gm',
    'com.instagram.android',
    'com.facebook.katana',
    'com.zhiliaoapp.musically',
    'com.twitter.android',
    'com.snapchat.android',
  };

  // Priority 1: Currency symbol + amount
  static final RegExp _symbolAmountRegex = RegExp(
    r'₹\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
  );

  // Priority 2: Currency code + amount
  static final RegExp _codeAmountRegex = RegExp(
    r'\b(?:INR|Rs\.?)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  // Priority 3: Transaction keyword / debit-credit phrase + numeric amount (e.g. `debited by 400.00`)
  static final RegExp _keywordAmountRegex = RegExp(
    r'\b(?:debited\s+by|credited\s+with|credited\s+by|paid|sent|received|transferred|spent|withdrawn|payment\s+of|refund\s+of|amount\s*:?|amt\s*:?)\s*(?:INR|Rs\.?|₹)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _refStripRegex = RegExp(
    r'(?:(?:UPI\s*(?:Ref(?:\s*No\.?)?|ID)|UTR|Ref(?:\s*No\.?)?|Refno)\s*[:#-]?\s*[A-Za-z0-9]{6,24}|A/C\s*[Xx*]*\d{2,16})',
    caseSensitive: false,
  );

  static final RegExp _noiseOrPromoRegex = RegExp(
    r'\b(?:OTP|one[- ]time\s+password|verification\s+code|do\s+not\s+share\s+this\s+code|bill\s+payment\s+reminder|is\s+eligible|pre[- ]?approved|payment\s+offers?|call\s+this\s+number|truecaller|missed\s+call|apply\s+now|available\s+balance|balance\s+is|new\s+login|login\s+alert|recharge\s+now|loan\s+(?:offer|up\s+to))\b',
    caseSensitive: false,
  );

  static final RegExp _nonPaymentOrderRegex = RegExp(
    r'\b(?:order\s+(?:is\s+)?(?:placed|confirmed|shipped|delivered)|out\s+for\s+delivery|arriving\s+today)\b',
    caseSensitive: false,
  );

  static final RegExp _strongPhraseRegex = RegExp(
    r'\b(?:debited|credited|sent|received|paid|transferred|upi\s+transaction|transaction\s+successful|payment\s+(?:of|successful|completed)|a/c\s+[Xx*\d]+\s+(?:debited|credited)|refund\s+(?:of|processed|credited))\b',
    caseSensitive: false,
  );

  static final RegExp _outgoingRegex = RegExp(
    r'\b(?:debited|paid|sent|spent|transferred|withdrawn|payment\s+of|debited\s+by|trf\s+to)\b',
    caseSensitive: false,
  );

  static final RegExp _incomingRegex = RegExp(
    r'\b(?:credited|received|refund|cashback|deposited|reversed|credited\s+with)\b',
    caseSensitive: false,
  );

  static final RegExp _refundRegex = RegExp(
    r'\b(?:refund|reversed|reversal)\b',
    caseSensitive: false,
  );

  static final RegExp _trfToRegex = RegExp(
    r'\b(?:trf\s+to|transferred\s+to)\s+([A-Za-z0-9@._&\- ]{2,42}?)(?=\s+(?:Refno|Ref|UPI|UTR|on|via|dated|₹|INR|Rs|\d{2}[-/])|$)',
    caseSensitive: false,
  );

  static final RegExp _toMerchantRegex = RegExp(
    r'\b(?:to|at)\s+([A-Za-z0-9@._&\- ]{2,42}?)(?=\s+(?:Refno|Ref|UPI|UTR|was|is|successful|on|via|paid|₹|INR|Rs|\d{2}[-/])|$)',
    caseSensitive: false,
  );

  static final RegExp _fromPayeeRegex = RegExp(
    r'\bfrom\s+([A-Za-z0-9@._&\- ]{2,42}?)(?=\s+(?:Refno|Ref|UPI|UTR|on|via|credited|₹|INR|Rs|\d{2}[-/])|$)',
    caseSensitive: false,
  );

  static final RegExp _refRegex = RegExp(
    r'(?:UPI\s*(?:Ref(?:\s*No\.?)?|ID)|UTR|Refno|Ref(?:\s*No\.?)?)\s*[:#-]?\s*([A-Za-z0-9]{8,24})',
    caseSensitive: false,
  );

  static final Map<RegExp, String> _bankPatterns = {
    RegExp(r'(?:SBI|State Bank)', caseSensitive: false): 'SBI',
    RegExp(r'\bHDFC\b', caseSensitive: false): 'HDFC',
    RegExp(r'\bICICI\b', caseSensitive: false): 'ICICI',
    RegExp(r'\bAxis\b', caseSensitive: false): 'Axis',
    RegExp(r'\bKotak\b', caseSensitive: false): 'Kotak',
    RegExp(r'\bPNB\b', caseSensitive: false): 'PNB',
    RegExp(r'\bBOB|Bank of Baroda\b', caseSensitive: false): 'BOB',
  };

  static ({String name, SourceCategory category}) _resolveSource(
    String packageName,
  ) {
    final trimmed = packageName.trim();
    if (_blockedPackages.contains(trimmed)) {
      return (name: 'Blocked', category: SourceCategory.blocked);
    }
    final known = _knownSources[trimmed];
    if (known != null) return known;
    return (name: _fallbackAppName(trimmed), category: SourceCategory.unknown);
  }

  static String resolveSourceAppName(String packageName) =>
      _resolveSource(packageName).name;

  static String _fallbackAppName(String trimmed) {
    final parts = trimmed.split('.').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'Unknown App';
    final candidate = parts.last;
    if (candidate == 'app' || candidate == 'user' || candidate == 'android') {
      if (parts.length >= 2) return _capitalize(parts[parts.length - 2]);
    }
    return _capitalize(candidate);
  }

  static ParsedPaymentDetails parse(DetectedNotificationCandidate candidate) {
    return parseRaw(
      packageName: candidate.packageName,
      title: candidate.title,
      text: candidate.text,
    );
  }

  static ParsedPaymentDetails parseRaw({
    required String packageName,
    required String title,
    required String text,
  }) {
    final source = _resolveSource(packageName);
    final combined = '${title.trim()} ${text.trim()}'.trim();

    if (source.category == SourceCategory.blocked ||
        source.category == SourceCategory.unknown) {
      return ParsedPaymentDetails(
        sourceAppName: source.name,
        sourceCategory: source.category,
        direction: PaymentDirection.unknown,
        confidence: 0.0,
        confidenceScore: 0,
        isRejected: true,
      );
    }

    if (_noiseOrPromoRegex.hasMatch(combined)) {
      return ParsedPaymentDetails(
        sourceAppName: source.name,
        sourceCategory: source.category,
        direction: PaymentDirection.unknown,
        confidence: 0.0,
        confidenceScore: 0,
        isRejected: true,
      );
    }

    final hasExplicitPayment = _strongPhraseRegex.hasMatch(combined);
    if (_nonPaymentOrderRegex.hasMatch(combined) && !hasExplicitPayment) {
      return ParsedPaymentDetails(
        sourceAppName: source.name,
        sourceCategory: source.category,
        direction: PaymentDirection.unknown,
        confidence: 0.0,
        confidenceScore: 0,
        isRejected: true,
      );
    }

    final amountPaise = _extractAmountPaise(combined);
    final isRefund = _refundRegex.hasMatch(combined);
    final direction = _detectDirection(combined, isRefund: isRefund);
    final transactionRef = _extractTransactionRef(combined);
    final merchantOrPayee = _extractMerchantOrPayee(
      title: title,
      text: text,
      direction: direction,
      source: source,
    );
    final bankName = _detectBankName(combined);

    var score = 0;
    score += 30; // Known financial / SMS / supported merchant source
    if (hasExplicitPayment) score += 25;
    if (amountPaise != null && amountPaise > 0) {
      score += 20;
    } else {
      score -= 30;
    }
    if (direction != PaymentDirection.unknown) score += 15;
    if (transactionRef != null && transactionRef.isNotEmpty) score += 10;
    if (merchantOrPayee != null && merchantOrPayee.isNotEmpty) score += 5;

    if (score < 0) score = 0;
    if (score > 100) score = 100;

    final isRejected = score < 60;

    return ParsedPaymentDetails(
      sourceAppName: source.name,
      sourceCategory: source.category,
      direction: direction,
      confidence: score / 100.0,
      confidenceScore: score,
      isRejected: isRejected,
      isRefund: isRefund,
      bankName: bankName,
      amountPaise: amountPaise,
      merchantOrPayee: merchantOrPayee,
      transactionRef: transactionRef,
    );
  }

  static int? _extractAmountPaise(String combined) {
    // Strip reference / account tokens so 12-digit UPI refs are never parsed as amounts.
    final sanitized = combined.replaceAll(_refStripRegex, ' ');

    final match = _symbolAmountRegex.firstMatch(sanitized) ??
        _codeAmountRegex.firstMatch(sanitized) ??
        _keywordAmountRegex.firstMatch(sanitized);
    if (match == null) return null;

    final rawNum = match.group(1)?.replaceAll(',', '').trim();
    if (rawNum == null || rawNum.isEmpty) return null;
    final parts = rawNum.split('.');
    final rupees = int.tryParse(parts[0]);
    if (rupees == null || rupees <= 0 || rupees > 10000000) return null;

    var paise = 0;
    if (parts.length > 1) {
      final frac = parts[1].padRight(2, '0').substring(0, 2);
      paise = int.tryParse(frac) ?? 0;
    }
    final total = rupees * 100 + paise;
    return total > 0 ? total : null;
  }

  static PaymentDirection _detectDirection(
    String combined, {
    required bool isRefund,
  }) {
    if (isRefund) return PaymentDirection.incoming;
    final hasOut = _outgoingRegex.hasMatch(combined);
    final hasIn = _incomingRegex.hasMatch(combined);
    if (hasOut && !hasIn) return PaymentDirection.outgoing;
    if (hasIn && !hasOut) return PaymentDirection.incoming;
    return PaymentDirection.unknown;
  }

  static String? _extractMerchantOrPayee({
    required String title,
    required String text,
    required PaymentDirection direction,
    required ({String name, SourceCategory category}) source,
  }) {
    final combined = '${title.trim()} ${text.trim()}'.trim();

    final trfMatch = _trfToRegex.firstMatch(combined);
    if (trfMatch != null) {
      return _cleanEntity(trfMatch.group(1));
    }

    if (direction == PaymentDirection.incoming) {
      final fromMatch = _fromPayeeRegex.firstMatch(combined);
      if (fromMatch != null) {
        return _cleanEntity(fromMatch.group(1));
      }
    } else {
      final toMatch = _toMerchantRegex.firstMatch(combined);
      if (toMatch != null) {
        return _cleanEntity(toMatch.group(1));
      }
    }

    if (source.category == SourceCategory.ecommerce) {
      return source.name;
    }
    return null;
  }

  static String? _cleanEntity(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.length < 2) return null;
    if (RegExp(r'^\d+$').hasMatch(cleaned)) return null;
    return cleaned;
  }

  static String? _extractTransactionRef(String combined) {
    final match = _refRegex.firstMatch(combined);
    return match?.group(1)?.trim();
  }

  static String? _detectBankName(String combined) {
    for (final entry in _bankPatterns.entries) {
      if (entry.key.hasMatch(combined)) return entry.value;
    }
    return null;
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return '${s[0].toUpperCase()}${s.substring(1)}';
  }
}
