class AppConstants {
  static const String appName = 'FlowSense AI';
  static const String appTagline = 'AI-Powered User Flow Analysis & UX Optimization';
  
  // Platform Types
  static const List<String> supportedPlatforms = [
    'Android',
    'iOS',
    'Web',
    'Desktop',
  ];

  // Screen Categories
  static const List<String> screenCategories = [
    'Login Screen',
    'Registration Screen',
    'Home Screen / Dashboard',
    'Product / Content Detail Page',
    'Search & Discovery',
    'Profile & Account',
    'Cart Page',
    'Checkout Flow',
    'Payment Gateway',
    'Settings & Preferences',
    'Custom Screen',
  ];

  // User Simulation Personas
  static const List<Map<String, String>> personas = [
    {
      'id': 'first_time',
      'name': 'First-Time User',
      'desc': 'Exploratory behavior, high dependency on visual cues and explicit CTAs.',
    },
    {
      'id': 'experienced',
      'name': 'Experienced User',
      'desc': 'Fast navigation, shortcuts, low tolerance for excessive confirmation steps.',
    },
    {
      'id': 'elderly',
      'name': 'Elderly / Accessible User',
      'desc': 'Requires high contrast, larger touch targets, and clear step-by-step guidance.',
    },
    {
      'id': 'power',
      'name': 'Power User',
      'desc': 'Multi-tasking, dense information seeking, efficient path optimization.',
    },
  ];
}
