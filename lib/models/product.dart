class Product {
  final String barcode; // المعرف الرئيسي (كود بار)
  final String name;
  final double price; // سعر البيع
  final double purchasePrice; // سعر الشراء (التكلفة) - لحساب الأرباح
  final int quantity; // الكمية المتوفرة في المخزون
  final String category;

  Product({
    required this.barcode,
    required this.name,
    required this.price,
    this.purchasePrice = 0,
    required this.quantity,
    this.category = '',
  });

  /// هامش الربح لكل وحدة
  double get profitPerUnit => price - purchasePrice;

  Product copyWith({
    String? barcode,
    String? name,
    double? price,
    double? purchasePrice,
    int? quantity,
    String? category,
  }) {
    return Product(
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      price: price ?? this.price,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'barcode': barcode,
      'name': name,
      'price': price,
      'purchase_price': purchasePrice,
      'quantity': quantity,
      'category': category,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      barcode: map['barcode'] as String,
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
      purchasePrice: (map['purchase_price'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num).toInt(),
      category: map['category'] as String? ?? '',
    );
  }

  @override
  String toString() =>
      'Product(barcode: $barcode, name: $name, price: $price, purchasePrice: $purchasePrice, quantity: $quantity)';
}
