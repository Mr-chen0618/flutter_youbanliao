enum HomeFeedKindEnum {
  recommended('recommended', '推荐'),
  companions('companions', '友伴'),
  newcomers('newcomers', '新人'),
  activities('activities', '活动');

  const HomeFeedKindEnum(this.value, this.label);
  final String value;
  final String label;

  static HomeFeedKindEnum fromValue(String? value) => values.firstWhere(
    (kind) => kind.value == value,
    orElse: () => recommended,
  );
}
