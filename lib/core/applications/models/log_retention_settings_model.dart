class LogRetentionSettingsModel {
  LogRetentionSettingsModel({this.enabled = true, this.retentionDays = 30}) {
    if (retentionDays <= 0) {
      throw ArgumentError.value(
        retentionDays,
        'retentionDays',
        'Must be greater than zero.',
      );
    }
  }

  final bool enabled;
  final int retentionDays;

  Duration get retentionPeriod => Duration(days: retentionDays);

  LogRetentionSettingsModel copyWith({bool? enabled, int? retentionDays}) {
    return LogRetentionSettingsModel(
      enabled: enabled ?? this.enabled,
      retentionDays: retentionDays ?? this.retentionDays,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LogRetentionSettingsModel &&
          other.enabled == enabled &&
          other.retentionDays == retentionDays;

  @override
  int get hashCode => Object.hash(enabled, retentionDays);
}
