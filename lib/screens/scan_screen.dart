import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../services/database_helper.dart';
import '../models/product.dart';
import 'product_form_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  bool _isProcessing = false;
  String? _lastMessage;
  Color _messageColor = Colors.green;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final code = barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    setState(() => _isProcessing = true);

    final product = await DatabaseHelper.instance.getProductByBarcode(code);

    if (!mounted) return;

    if (product == null) {
      _showMessage('منتج غير معروف: $code', Colors.red);
      final add = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('منتج غير موجود'),
          content: Text('لا يوجد منتج بالكود $code في قاعدة البيانات.\nهل تريد إضافته الآن؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('إضافة منتج'),
            ),
          ],
        ),
      );

      if (add == true && mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductFormScreen(initialBarcode: code),
          ),
        );
      }
    } else {
      final cart = context.read<CartProvider>();
      final error = cart.addProduct(product);
      if (error != null) {
        _showMessage(error, Colors.red);
      } else {
        _showMessage('تمت إضافة "${product.name}" للسلة', Colors.green);
      }
    }

    // فترة قصيرة قبل السماح بمسح جديد لتفادي التكرار السريع
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _isProcessing = false);
  }

  void _showMessage(String message, Color color) {
    setState(() {
      _lastMessage = message;
      _messageColor = color;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('مسح الباركود'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          // إطار توجيه للمسح
          Center(
            child: Container(
              width: 260,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_lastMessage != null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Material(
                color: _messageColor,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _lastMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: FilledButton.icon(
              icon: const Icon(Icons.shopping_cart),
              label: Text('عرض السلة (${cart.itemCount} منتج - ${cart.total.toStringAsFixed(2)} د.ج)'),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}
