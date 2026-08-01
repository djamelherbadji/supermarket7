import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);

  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get total => _items.fold(0, (sum, item) => sum + item.total);

  /// إضافة منتج للسلة، وإذا كان موجودًا مسبقًا يزيد الكمية
  String? addProduct(Product product, {int quantity = 1}) {
    final index = _items.indexWhere((i) => i.product.barcode == product.barcode);
    final currentQtyInCart = index >= 0 ? _items[index].quantity : 0;

    if (currentQtyInCart + quantity > product.quantity) {
      return 'الكمية المطلوبة غير متوفرة في المخزون (المتوفر: ${product.quantity})';
    }

    if (index >= 0) {
      _items[index].quantity += quantity;
    } else {
      _items.add(CartItem(product: product, quantity: quantity));
    }
    notifyListeners();
    return null; // نجاح
  }

  void updateQuantity(String barcode, int quantity) {
    final index = _items.indexWhere((i) => i.product.barcode == barcode);
    if (index < 0) return;
    if (quantity <= 0) {
      _items.removeAt(index);
    } else {
      _items[index].quantity = quantity;
    }
    notifyListeners();
  }

  void removeProduct(String barcode) {
    _items.removeWhere((i) => i.product.barcode == barcode);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
