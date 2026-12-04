enum SupportResourceType { phone, link, app, email }

class SupportResource {
  final String label;
  final String value;
  final SupportResourceType type;

  SupportResource({
    required this.label,
    required this.value,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
    'label': label,
    'value': value,
    'type': type.toString(),
  };

  factory SupportResource.fromJson(Map<String, dynamic> json) => SupportResource(
    label: json['label'] as String,
    value: json['value'] as String,
    type: SupportResourceType.values.firstWhere(
      (e) => e.toString() == json['type'],
    ),
  );
}

class SupportCard {
  final String locale;
  final List<SupportResource> resources;
  final String empathyMessage;
  final DateTime createdAt;

  SupportCard({
    required this.locale,
    required this.resources,
    required this.empathyMessage,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'locale': locale,
    'resources': resources.map((r) => r.toJson()).toList(),
    'empathyMessage': empathyMessage,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SupportCard.fromJson(Map<String, dynamic> json) => SupportCard(
    locale: json['locale'] as String,
    resources: (json['resources'] as List<dynamic>)
        .map((r) => SupportResource.fromJson(r as Map<String, dynamic>))
        .toList(),
    empathyMessage: json['empathyMessage'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
