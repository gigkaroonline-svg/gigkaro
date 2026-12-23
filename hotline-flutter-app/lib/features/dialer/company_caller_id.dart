import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Company number shown to the candidate. Recruiter mobiles are not stored
/// here, so the preview cannot reveal a personal number.
class CompanyCallerId {
  const CompanyCallerId({
    required this.id,
    required this.company,
    required this.detail,
    required this.number,
  });

  final String id;
  final String company;
  final String detail;
  final String number;

  /// What the candidate sees. Company desk only.
  String get candidateFacing => '$company · $number';
}

abstract final class CompanyCallerIds {
  static const earlyjobs = 'cid_earlyjobs';

  static const all = <CompanyCallerId>[
    CompanyCallerId(
      id: earlyjobs,
      company: 'GigKaro',
      detail: 'Main desk',
      number: '+91 44 4000 1000',
    ),
    CompanyCallerId(
      id: 'cid_northstar',
      company: 'Northstar Logistics',
      detail: 'Chennai hiring',
      number: '+91 44 4012 8800',
    ),
    CompanyCallerId(
      id: 'cid_veda',
      company: 'Veda Insurance',
      detail: 'Bengaluru desk',
      number: '+91 80 4567 2200',
    ),
    CompanyCallerId(
      id: 'cid_coastline',
      company: 'Coastline BPO',
      detail: 'Hyderabad desk',
      number: '+91 40 3988 1100',
    ),
    CompanyCallerId(
      id: 'cid_saffron',
      company: 'Saffron EdTech',
      detail: 'Pune desk',
      number: '+91 20 4122 6600',
    ),
    CompanyCallerId(
      id: 'cid_horizon',
      company: 'Horizon Hospitals',
      detail: 'Chennai desk',
      number: '+91 44 4355 7700',
    ),
  ];
}

CompanyCallerId companyCallerIdById(String? id) {
  for (final callerId in CompanyCallerIds.all) {
    if (callerId.id == id) return callerId;
  }
  return CompanyCallerIds.all.first;
}

final selectedCallerIdProvider = NotifierProvider<SelectedCallerId, String>(
  SelectedCallerId.new,
);

class SelectedCallerId extends Notifier<String> {
  @override
  String build() => CompanyCallerIds.earlyjobs;

  void select(String id) {
    if (CompanyCallerIds.all.every((item) => item.id != id)) return;
    state = id;
  }
}
