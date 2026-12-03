import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum JobSort { relevance, payHighLow, distance, newest }

/// Candidate-facing job — mapped from `GET /jobs` / `GET /jobs/:slug`.
class Job {
  const Job({
    required this.id,
    required this.slug,
    required this.title,
    required this.company,
    required this.category,
    required this.city,
    required this.pincode,
    required this.area,
    required this.payLabel,
    required this.salaryMin,
    required this.salaryMax,
    required this.payAmount,
    required this.distanceKm,
    required this.postedAt,
    required this.tag,
    required this.vehicle,
    required this.shift,
    required this.employmentType,
    required this.openings,
    required this.immediateJoining,
    required this.verified,
    required this.description,
    required this.requirements,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.initials,
    required this.logoBg,
    required this.logoFg,
    this.companyLogo,
    this.status,
  });

  final String id;
  final String slug;
  final String title;
  final String company;
  final String category;
  final String city;
  final String pincode;
  final String area;
  final String payLabel;
  final int salaryMin;
  final int salaryMax;
  final int payAmount;
  final double distanceKm;
  final DateTime postedAt;
  final String tag;
  final String vehicle;
  final String shift;
  final String employmentType;
  final int openings;
  final bool immediateJoining;
  final bool verified;
  final String description;
  final List<String> requirements;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String initials;
  final Color logoBg;
  final Color logoFg;
  final String? companyLogo;
  final String? status;

  String get locationLabel => area.isNotEmpty ? '$area, $city' : city;

  String get salaryRangeLabel {
    final min = _inr(salaryMin);
    final max = _inr(salaryMax);
    final unit = payLabel.toLowerCase().contains('day') ? 'day' : 'm';
    if (salaryMin == salaryMax) return '₹$min/$unit';
    return '₹$min–$max/$unit';
  }

  /// Tags shown on list cards — never includes "Flexible shifts".
  List<String> get listTags {
    final tags = <String>[employmentType];
    final shiftLabel = shift.trim();
    if (shiftLabel.isNotEmpty && shiftLabel.toLowerCase() != 'flexible') {
      tags.add(
        shiftLabel.toLowerCase().contains('shift')
            ? shiftLabel
            : '$shiftLabel Shift',
      );
    }
    return tags;
  }

  static String _inr(int value) => value.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  /// API-shaped map so [Job.fromJson] can rebuild icons/colors after cache restore.
  Map<String, dynamic> toCacheJson() {
    final salaryType =
        payLabel.toLowerCase().contains('day') ? 'daily' : 'monthly';
    return {
      'id': id,
      'slug': slug,
      'title': title,
      'company': company,
      'category': category,
      'city': city,
      'pincode': pincode,
      'locality': area,
      'salaryMin': salaryMin,
      'salaryMax': salaryMax,
      'salaryType': salaryType,
      'postedAt': postedAt.toIso8601String(),
      'requirements': requirements,
      'companyLogo': companyLogo,
      'immediateJoining': immediateJoining,
      'distanceKm': distanceKm,
      'vehicle': vehicle,
      'shift': shift,
      'employmentType': employmentType,
      'openings': openings,
      'verified': verified,
      'description': description,
      'status': status,
      'initials': initials,
    };
  }

  factory Job.fromJson(Map<String, dynamic> json) {
    final salaryMin = _asInt(json['salaryMin']);
    final salaryMax = _asInt(json['salaryMax']);
    final salaryType = (json['salaryType'] as String?)?.toLowerCase() ?? 'monthly';
    final unit = salaryType.contains('day') ? 'day' : 'm';
    final payLabel = salaryMin == salaryMax
        ? '₹${_inr(salaryMin)}/$unit'
        : '₹${_inr(salaryMin)}–${_inr(salaryMax)}/$unit';

    final category = (json['category'] as String?)?.trim() ?? '';
    final visuals = _categoryVisuals(category);
    final colorHex = (json['color'] as String?)?.trim() ?? '';
    final logoBg = _parseColor(colorHex) ?? visuals.logoBg;
    final initials = (json['initials'] as String?)?.trim().isNotEmpty == true
        ? (json['initials'] as String).trim()
        : _initialsFromCompany((json['company'] as String?) ?? '');

    final postedRaw = json['postedAt'];
    final postedAt = postedRaw is String
        ? DateTime.tryParse(postedRaw) ?? DateTime.now()
        : DateTime.now();

    final requirements = <String>[];
    final rawReqs = json['requirements'];
    if (rawReqs is List) {
      for (final item in rawReqs) {
        final text = item?.toString().trim() ?? '';
        if (text.isNotEmpty) requirements.add(text);
      }
    }

    final logo = (json['companyLogo'] as String?)?.trim();
    final immediate = json['immediateJoining'] == true;
    final distance = _asDouble(json['distanceKm']);

    return Job(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      slug: (json['slug'] as String?)?.trim() ?? '',
      title: (json['title'] as String?)?.trim() ?? 'Job',
      company: (json['company'] as String?)?.trim() ?? '',
      category: category.isEmpty ? 'General' : category,
      city: (json['city'] as String?)?.trim() ?? '',
      pincode: (json['pincode'] as String?)?.trim() ?? '',
      area: (json['locality'] as String?)?.trim() ??
          (json['area'] as String?)?.trim() ??
          '',
      payLabel: payLabel,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      payAmount: ((salaryMin + salaryMax) / 2).round(),
      distanceKm: distance,
      postedAt: postedAt,
      tag: immediate
          ? 'Same day'
          : (distance > 0 && distance <= 3 ? 'Near you' : 'Open'),
      vehicle: (json['vehicle'] as String?)?.trim() ?? 'No vehicle required',
      shift: (json['shift'] as String?)?.trim() ?? 'Flexible',
      employmentType:
          (json['employmentType'] as String?)?.trim() ?? 'Full-time',
      openings: _asInt(json['openings']),
      immediateJoining: immediate,
      verified: json['verified'] == true,
      description: (json['description'] as String?)?.trim() ?? '',
      requirements: requirements,
      icon: visuals.icon,
      iconBg: visuals.iconBg,
      iconFg: visuals.iconFg,
      initials: initials,
      logoBg: logoBg,
      logoFg: Colors.white,
      companyLogo: (logo == null || logo.isEmpty) ? null : logo,
      status: (json['status'] as String?)?.trim(),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static Color? _parseColor(String hex) {
    final cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length != 6 && cleaned.length != 8) return null;
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return null;
    return Color(cleaned.length == 6 ? (0xFF000000 | value) : value);
  }

  static String _initialsFromCompany(String company) {
    final parts = company
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'GK';
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  static ({IconData icon, Color iconBg, Color iconFg, Color logoBg})
      _categoryVisuals(String category) {
    final key = category.toLowerCase();
    if (key.contains('deliver') || key.contains('rider') || key.contains('driver')) {
      return (
        icon: Icons.delivery_dining_outlined,
        iconBg: AppColors.blueBg,
        iconFg: AppColors.blueFg,
        logoBg: const Color(0xFFFF6B35),
      );
    }
    if (key.contains('warehouse') || key.contains('pack')) {
      return (
        icon: Icons.inventory_2_outlined,
        iconBg: AppColors.amberBg,
        iconFg: AppColors.amberFg,
        logoBg: const Color(0xFF0D9488),
      );
    }
    if (key.contains('store') || key.contains('retail')) {
      return (
        icon: Icons.storefront_outlined,
        iconBg: AppColors.violetBg,
        iconFg: AppColors.violetFg,
        logoBg: const Color(0xFF4F46E5),
      );
    }
    if (key.contains('ev') || key.contains('green')) {
      return (
        icon: Icons.electric_moped_outlined,
        iconBg: AppColors.tealBg,
        iconFg: AppColors.tealFg,
        logoBg: const Color(0xFF059669),
      );
    }
    return (
      icon: Icons.work_outline,
      iconBg: AppColors.blueBg,
      iconFg: AppColors.blueFg,
      logoBg: AppColors.primary,
    );
  }

  static List<Job> sorted(List<Job> source, JobSort sort) {
    final list = List<Job>.from(source);
    switch (sort) {
      case JobSort.relevance:
        list.sort((a, b) {
          final byDistance = a.distanceKm.compareTo(b.distanceKm);
          if (byDistance != 0) return byDistance;
          return b.postedAt.compareTo(a.postedAt);
        });
      case JobSort.payHighLow:
        list.sort((a, b) => b.payAmount.compareTo(a.payAmount));
      case JobSort.distance:
        list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      case JobSort.newest:
        list.sort((a, b) => b.postedAt.compareTo(a.postedAt));
    }
    return list;
  }
}
