import '../utils/json_parsers.dart';

class Student {
  final String id;
  final String fullName;
  final int age;
  final String? avatarUrl;
  final String? halaqahId;
  final String halaqahName;
  final String? parentId;
  final String parentName;
  final String parentPhone;
  final String? parentEmail;
  final DateTime? dateOfBirth;
  final String? gender; // 'male', 'female', or null
  final String? city;
  final String? woreda;
  final String? educationStatus;
  final int currentJuz;
  final int currentSurah;
  final int currentAyah;
  final String monthlyFeeStatus; // 'paid', 'pending', 'overdue'
  final double monthlyFeeAmount;
  final DateTime enrollmentDate;
  final String sponsorshipType; // 'none', 'full', 'partial'
  final double monthlyTuitionAmount;
  final double sponsoredDiscountAmount;
  final bool registrationFeePaid;
  final DateTime createdAt;

  const Student({
    required this.id,
    required this.fullName,
    this.age = 8,
    this.avatarUrl,
    this.halaqahId,
    this.halaqahName = 'Class',
    this.parentId,
    this.parentName = 'Parent',
    this.parentPhone = '',
    this.parentEmail,
    this.dateOfBirth,
    this.gender,
    this.city,
    this.woreda,
    this.educationStatus,
    this.currentJuz = 30,
    this.currentSurah = 78,
    this.currentAyah = 1,
    this.monthlyFeeStatus = 'pending',
    this.monthlyFeeAmount = 500.0,
    DateTime? enrollmentDate,
    this.sponsorshipType = 'none',
    this.monthlyTuitionAmount = 500.0,
    this.sponsoredDiscountAmount = 0.0,
    this.registrationFeePaid = false,
    required this.createdAt,
  }) : enrollmentDate = enrollmentDate ?? createdAt;

  bool get isFullySponsored => sponsorshipType.toLowerCase() == 'full';
  bool get isPartiallySponsored => sponsorshipType.toLowerCase() == 'partial';

  /// Compact joined origin string (`City, Woreda`), empty if both blank.
  String get locationSummary {
    final parts = [
      if (city != null && city!.trim().isNotEmpty) city!.trim(),
      if (woreda != null && woreda!.trim().isNotEmpty) woreda!.trim(),
    ];
    return parts.join(', ');
  }

  double get netMonthlyPayable {
    if (isFullySponsored) return 0.0;
    if (isPartiallySponsored) {
      final net = monthlyTuitionAmount - sponsoredDiscountAmount;
      return net > 0 ? net : 0.0;
    }
    return monthlyTuitionAmount;
  }

  static String normalizeSponsorshipType(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    if (normalized == 'full' || normalized == 'partial') {
      return normalized;
    }
    return 'none';
  }

  static String? normalizeGender(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == 'male' || normalized == 'female') {
      return normalized;
    }
    return null;
  }

  factory Student.fromJson(Map<String, dynamic> json) {
    final halaqahMap = JsonParsers.asMap(json['halaqahs']);
    final created = JsonParsers.asDateTime(json['created_at']);
    final monthlyAmt =
        JsonParsers.asDouble(json['monthly_tuition_amount'], 500.0);
    return Student(
      id: JsonParsers.asString(json['id']),
      fullName: JsonParsers.asNullableString(json['full_name']) ?? 'Student',
      age: JsonParsers.asInt(json['age'], 8),
      avatarUrl: JsonParsers.asNullableString(json['avatar_url']),
      halaqahId: JsonParsers.asNullableString(json['halaqah_id']),
      halaqahName: JsonParsers.asNullableString(json['halaqah_name']) ??
          JsonParsers.asNullableString(halaqahMap?['name']) ??
          'Class',
      parentId: JsonParsers.asNullableString(json['parent_id']),
      parentName: JsonParsers.asNullableString(json['parent_name']) ?? 'Parent',
      parentPhone: JsonParsers.asString(json['parent_phone']),
      parentEmail: JsonParsers.asNullableString(json['parent_email']),
      dateOfBirth: JsonParsers.asNullableDateTime(json['date_of_birth']),
      gender: normalizeGender(JsonParsers.asNullableString(json['gender'])),
      city: JsonParsers.asNullableString(json['city']),
      woreda: JsonParsers.asNullableString(json['woreda']),
      educationStatus: JsonParsers.asNullableString(json['education_status']),
      currentJuz: JsonParsers.asInt(json['current_juz'], 30),
      currentSurah: JsonParsers.asInt(json['current_surah'], 78),
      currentAyah: JsonParsers.asInt(json['current_ayah'], 1),
      monthlyFeeStatus:
          JsonParsers.asNullableString(json['monthly_fee_status']) ?? 'pending',
      monthlyFeeAmount:
          JsonParsers.asDouble(json['monthly_fee_amount'], monthlyAmt),
      enrollmentDate:
          JsonParsers.asNullableDateTime(json['enrollment_date']) ?? created,
      sponsorshipType: normalizeSponsorshipType(
        JsonParsers.asNullableString(json['sponsorship_type']),
      ),
      monthlyTuitionAmount: monthlyAmt,
      sponsoredDiscountAmount:
          JsonParsers.asDouble(json['sponsored_discount_amount'], 0.0),
      registrationFeePaid: json['registration_fee_paid'] == true,
      createdAt: created,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'age': age,
      'avatar_url': avatarUrl,
      'halaqah_id': halaqahId,
      'halaqah_name': halaqahName,
      'parent_id': parentId,
      'parent_name': parentName,
      'parent_phone': parentPhone,
      'parent_email': parentEmail,
      'current_juz': currentJuz,
      'current_surah': currentSurah,
      'current_ayah': currentAyah,
      'monthly_fee_status': monthlyFeeStatus,
      'monthly_fee_amount': monthlyFeeAmount,
      'enrollment_date': enrollmentDate.toIso8601String().substring(0, 10),
      'sponsorship_type': sponsorshipType,
      'monthly_tuition_amount': monthlyTuitionAmount,
      'sponsored_discount_amount': sponsoredDiscountAmount,
      'registration_fee_paid': registrationFeePaid,
      'date_of_birth': dateOfBirth?.toIso8601String(),
      'gender': gender,
      'city': city,
      'woreda': woreda,
      'education_status': educationStatus,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Student copyWith({
    String? fullName,
    int? age,
    String? avatarUrl,
    String? halaqahId,
    String? halaqahName,
    String? parentId,
    String? parentName,
    String? parentPhone,
    String? parentEmail,
    String? gender,
    String? city,
    String? woreda,
    String? educationStatus,
    int? currentJuz,
    int? currentSurah,
    int? currentAyah,
    String? monthlyFeeStatus,
    double? monthlyFeeAmount,
    DateTime? enrollmentDate,
    String? sponsorshipType,
    double? monthlyTuitionAmount,
    double? sponsoredDiscountAmount,
    bool? registrationFeePaid,
  }) {
    return Student(
      id: id,
      fullName: fullName ?? this.fullName,
      age: age ?? this.age,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      halaqahId: halaqahId ?? this.halaqahId,
      halaqahName: halaqahName ?? this.halaqahName,
      parentId: parentId ?? this.parentId,
      parentName: parentName ?? this.parentName,
      parentPhone: parentPhone ?? this.parentPhone,
      parentEmail: parentEmail ?? this.parentEmail,
      dateOfBirth: dateOfBirth,
      gender: gender ?? this.gender,
      city: city ?? this.city,
      woreda: woreda ?? this.woreda,
      educationStatus: educationStatus ?? this.educationStatus,
      currentJuz: currentJuz ?? this.currentJuz,
      currentSurah: currentSurah ?? this.currentSurah,
      currentAyah: currentAyah ?? this.currentAyah,
      monthlyFeeStatus: monthlyFeeStatus ?? this.monthlyFeeStatus,
      monthlyFeeAmount: monthlyFeeAmount ?? this.monthlyFeeAmount,
      enrollmentDate: enrollmentDate ?? this.enrollmentDate,
      sponsorshipType: sponsorshipType != null
          ? normalizeSponsorshipType(sponsorshipType)
          : this.sponsorshipType,
      monthlyTuitionAmount: monthlyTuitionAmount ?? this.monthlyTuitionAmount,
      sponsoredDiscountAmount:
          sponsoredDiscountAmount ?? this.sponsoredDiscountAmount,
      registrationFeePaid: registrationFeePaid ?? this.registrationFeePaid,
      createdAt: createdAt,
    );
  }
}
