class PaymentMethodModel {
  final int id;
  final String name;
  final String? logo;
  final String? instruction;

  const PaymentMethodModel({
    required this.id,
    required this.name,
    this.logo,
    this.instruction,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) =>
      PaymentMethodModel(
        id: json['id'] as int,
        name: json['name'] as String,
        logo: json['logo'] as String?,
        instruction: json['instruction'] as String?,
      );
}
