enum LogCategoryEnum {
  developer,
  personal,
  system,
  business,
  security,
  network,
  performance,
  audit;

  String get label {
    return switch (this) {
      LogCategoryEnum.developer => 'Developer',
      LogCategoryEnum.personal => 'Personal',
      LogCategoryEnum.system => 'System',
      LogCategoryEnum.business => 'Business',
      LogCategoryEnum.security => 'Security',
      LogCategoryEnum.network => 'Network',
      LogCategoryEnum.performance => 'Performance',
      LogCategoryEnum.audit => 'Audit',
    };
  }
}
