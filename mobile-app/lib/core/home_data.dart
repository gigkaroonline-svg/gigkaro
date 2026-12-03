import 'package:material_ui/material_ui.dart';

import 'theme/app_colors.dart';

class HomeCategory {
  const HomeCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bg,
    required this.fg,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color bg;
  final Color fg;
}

class HomeCity {
  const HomeCity({
    required this.city,
    required this.slug,
    required this.state,
  });

  final String city;
  final String slug;
  final String state;
}

class HomeStep {
  const HomeStep({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
  });

  final String number;
  final String title;
  final String description;
  final IconData icon;
}

class HomeBenefit {
  const HomeBenefit({
    required this.title,
    required this.copy,
    required this.icon,
  });

  final String title;
  final String copy;
  final IconData icon;
}

/// Static copy of the website home page (UI only).
abstract final class HomeData {
  static const categories = <HomeCategory>[
    HomeCategory(
      id: 'delivery',
      title: 'Delivery',
      subtitle: 'Package & food delivery',
      icon: Icons.two_wheeler_outlined,
      bg: AppColors.blueBg,
      fg: AppColors.blueFg,
    ),
    HomeCategory(
      id: 'warehouse',
      title: 'Warehouse',
      subtitle: 'Packing & store work',
      icon: Icons.inventory_2_outlined,
      bg: AppColors.amberBg,
      fg: AppColors.amberFg,
    ),
    HomeCategory(
      id: 'logistics',
      title: 'Drivers',
      subtitle: 'Driving & logistics',
      icon: Icons.local_shipping_outlined,
      bg: AppColors.tealBg,
      fg: AppColors.tealFg,
    ),
    HomeCategory(
      id: 'technician',
      title: 'Technician',
      subtitle: 'Repair & install',
      icon: Icons.build_outlined,
      bg: AppColors.violetBg,
      fg: AppColors.violetFg,
    ),
    HomeCategory(
      id: 'electrician-plumber',
      title: 'Electrician & Plumber',
      subtitle: 'Wiring & plumbing',
      icon: Icons.electrical_services_outlined,
      bg: AppColors.orangeBg,
      fg: AppColors.orangeFg,
    ),
    HomeCategory(
      id: 'maintenance',
      title: 'Maintenance',
      subtitle: 'Facility upkeep',
      icon: Icons.settings_outlined,
      bg: AppColors.greenBg,
      fg: AppColors.greenFg,
    ),
    HomeCategory(
      id: 'machine-operator',
      title: 'Machine Operator',
      subtitle: 'Shop floor machines',
      icon: Icons.settings_suggest_outlined,
      bg: AppColors.slateBg,
      fg: AppColors.slateFg,
    ),
    HomeCategory(
      id: 'factory',
      title: 'Factory',
      subtitle: 'Production line work',
      icon: Icons.factory_outlined,
      bg: AppColors.roseBg,
      fg: AppColors.roseFg,
    ),
    HomeCategory(
      id: 'fitter-welder',
      title: 'Fitter & Welder',
      subtitle: 'Fitting & welding',
      icon: Icons.whatshot_outlined,
      bg: AppColors.orangeBg,
      fg: AppColors.orangeFg,
    ),
    HomeCategory(
      id: 'field',
      title: 'Field Service',
      subtitle: 'On-site jobs',
      icon: Icons.pin_drop_outlined,
      bg: AppColors.roseBg,
      fg: AppColors.roseFg,
    ),
    HomeCategory(
      id: 'telecaller',
      title: 'Telecaller',
      subtitle: 'Calls & sales',
      icon: Icons.headset_mic_outlined,
      bg: AppColors.blueBg,
      fg: AppColors.blueFg,
    ),
    HomeCategory(
      id: 'construction',
      title: 'Construction',
      subtitle: 'Building site work',
      icon: Icons.construction_outlined,
      bg: AppColors.amberBg,
      fg: AppColors.amberFg,
    ),
  ];

  static const cities = <HomeCity>[
    HomeCity(city: 'Bengaluru', slug: 'bengaluru', state: 'Karnataka'),
    HomeCity(city: 'Delhi NCR', slug: 'delhi', state: 'Delhi'),
    HomeCity(city: 'Mumbai', slug: 'mumbai', state: 'Maharashtra'),
    HomeCity(city: 'Hyderabad', slug: 'hyderabad', state: 'Telangana'),
    HomeCity(city: 'Chennai', slug: 'chennai', state: 'Tamil Nadu'),
    HomeCity(city: 'Pune', slug: 'pune', state: 'Maharashtra'),
    HomeCity(city: 'Kolkata', slug: 'kolkata', state: 'West Bengal'),
    HomeCity(city: 'Ahmedabad', slug: 'ahmedabad', state: 'Gujarat'),
    HomeCity(city: 'Jaipur', slug: 'jaipur', state: 'Rajasthan'),
    HomeCity(city: 'Noida', slug: 'noida', state: 'Uttar Pradesh'),
    HomeCity(city: 'Lucknow', slug: 'lucknow', state: 'Uttar Pradesh'),
    HomeCity(city: 'Indore', slug: 'indore', state: 'Madhya Pradesh'),
  ];

  static const steps = <HomeStep>[
    HomeStep(
      number: '01',
      title: 'Tell us where',
      description: 'Enter your pincode. Find work close to home.',
      icon: Icons.location_on_outlined,
    ),
    HomeStep(
      number: '02',
      title: 'Find your fit',
      description: 'Choose a job. Apply with a few simple details.',
      icon: Icons.bolt_outlined,
    ),
    HomeStep(
      number: '03',
      title: 'Make your next move',
      description: 'The recruiter contacts you for the next step.',
      icon: Icons.handshake_outlined,
    ),
  ];

  static const benefits = <HomeBenefit>[
    HomeBenefit(
      title: 'Close to home',
      copy: 'Spend less time travelling.',
      icon: Icons.location_on_outlined,
    ),
    HomeBenefit(
      title: 'Quick to apply',
      copy: 'No lengthy forms or CV needed.',
      icon: Icons.bolt_outlined,
    ),
    HomeBenefit(
      title: 'Verified opportunities',
      copy: 'Employer verification, made visible.',
      icon: Icons.verified_outlined,
    ),
    HomeBenefit(
      title: 'Work your way',
      copy: 'Full-time, part-time or flexible.',
      icon: Icons.schedule_outlined,
    ),
    HomeBenefit(
      title: 'Know what you’ll earn',
      copy: 'Clear earnings before you apply.',
      icon: Icons.account_balance_wallet_outlined,
    ),
    HomeBenefit(
      title: 'More ways to work',
      copy: 'Find the gig that fits your skills.',
      icon: Icons.layers_outlined,
    ),
  ];

  static const trustItems = <(IconData, String)>[
    (Icons.location_on_outlined, 'Jobs near you'),
    (Icons.verified_user_outlined, 'Verified employers'),
    (Icons.bolt_outlined, 'Quick applications'),
    (Icons.currency_rupee, 'Always free for candidates'),
  ];

  static const popularChips = <String>['Delivery', 'Warehouse', 'EV Rider'];
}
