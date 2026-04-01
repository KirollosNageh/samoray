/// Line item for the in-app store cart (persisted locally).
class CartItem {
  final String productId;
  final String title;
  final String? imagePath;
  final num unitPrice;
  final int quantity;

  const CartItem({
    required this.productId,
    required this.title,
    this.imagePath,
    required this.unitPrice,
    required this.quantity,
  });

  double get lineTotal => unitPrice.toDouble() * quantity;

  CartItem copyWith({
    String? productId,
    String? title,
    String? imagePath,
    num? unitPrice,
    int? quantity,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      title: title ?? this.title,
      imagePath: imagePath ?? this.imagePath,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'title': title,
        'imagePath': imagePath,
        'unitPrice': unitPrice,
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      productId: json['productId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      imagePath: json['imagePath']?.toString(),
      unitPrice: json['unitPrice'] is num
          ? json['unitPrice'] as num
          : num.tryParse('${json['unitPrice']}') ?? 0,
      quantity: (json['quantity'] is int)
          ? json['quantity'] as int
          : int.tryParse('${json['quantity']}') ?? 1,
    );
  }
}
