import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/user_profile.dart';
import '../services/firebase_service.dart';

class ShopProvider extends ChangeNotifier {
  bool initializing = true;
  bool firebaseAvailable = true;
  String? errorMessage;

  User? currentUser;
  UserProfile? profile;
  List<ProductModel> products = [];
  List<CartItemModel> cartItems = [];
  List<ProductModel> wishlist = [];
  List<OrderModel> orders = [];

  ShopProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await FirebaseService.init();
      firebaseAvailable = true;
      errorMessage = null;

      FirebaseService.authStateChanges.listen((user) async {
        currentUser = user;
        if (user != null) {
          try {
            await _loadUserData();
          } catch (e) {
            debugPrint('Error loading user data: $e');
          }
        } else {
          profile = null;
          cartItems = [];
          wishlist = [];
          orders = [];
        }
        notifyListeners();
      }, onError: (err) {
        debugPrint('Auth listener error: $err');
      });

      await loadProducts();
    } catch (error) {
      debugPrint('ShopProvider init error: $error');
      firebaseAvailable = false;
      errorMessage = error.toString();
      products = []; // Don't show sample data if we want real connection
    } finally {
      initializing = false;
      notifyListeners();
    }
  }

  Future<void> loadProducts() async {
    try {
      products = await FirebaseService.fetchProducts();
    } catch (error) {
      products = ProductModel.sampleProducts();
    }
    notifyListeners();
  }

  Future<void> _loadUserData() async {
    if (currentUser == null) return;
    profile = await FirebaseService.getProfile(currentUser!.uid) ??
        UserProfile(
          uid: currentUser!.uid,
          displayName: currentUser!.displayName ?? 'Guest',
          email: currentUser!.email ?? '',
        );
    cartItems = await FirebaseService.fetchCartItems(currentUser!.uid);
    wishlist = await FirebaseService.fetchWishlist(currentUser!.uid);
    orders = await FirebaseService.fetchOrders(currentUser!.uid);
    notifyListeners();
  }

  String _friendlyAuthMessage(FirebaseAuthException error, String defaultMessage) {
    switch (error.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account was found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      default:
        return error.message ?? defaultMessage;
    }
  }

  Future<String?> signIn(String email, String password) async {
    try {
      await FirebaseService.signIn(email, password);
      return null;
    } on FirebaseAuthException catch (error) {
      return _friendlyAuthMessage(error, 'Unable to sign in.');
    } catch (error) {
      return 'Unable to sign in at the moment.';
    }
  }

  Future<String?> register(String displayName, String email, String password) async {
    try {
      await FirebaseService.registerUser(displayName, email, password);
      return null;
    } on FirebaseAuthException catch (error) {
      return _friendlyAuthMessage(error, 'Unable to create account.');
    } catch (error) {
      return 'Unable to create account at the moment.';
    }
  }

  Future<void> signOut() async {
    await FirebaseService.signOut();
    currentUser = null;
    profile = null;
    cartItems = [];
    wishlist = [];
    orders = [];
    notifyListeners();
  }

  Future<void> updateDisplayName(String newName) async {
    if (currentUser == null || profile == null) return;
    
    try {
      // Update Firebase Auth display name
      await currentUser!.updateDisplayName(newName);
      await currentUser!.reload();
      currentUser = FirebaseAuth.instance.currentUser;

      // Update Firestore profile
      final updatedProfile = UserProfile(
        uid: profile!.uid,
        displayName: newName,
        email: profile!.email,
      );
      await FirebaseService.saveUserProfile(updatedProfile);
      
      profile = updatedProfile;
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating display name: $e');
      rethrow;
    }
  }

  Future<void> addToCart(ProductModel product,
      {int quantity = 1, String size = 'M', String color = 'Black'}) async {
    if (currentUser == null) return;
    final existing = cartItems.where((item) => item.product.id == product.id).toList();
    final cartItem = CartItemModel(
      id: product.id,
      product: product,
      quantity: existing.isNotEmpty ? existing.first.quantity + quantity : quantity,
      size: size,
      color: color,
    );
    cartItems.removeWhere((item) => item.product.id == product.id);
    cartItems.add(cartItem);
    notifyListeners();
    await FirebaseService.addOrUpdateCartItem(currentUser!.uid, cartItem);
  }

  Future<void> updateCartQuantity(String itemId, int quantity) async {
    if (currentUser == null) return;
    final index = cartItems.indexWhere((item) => item.id == itemId);
    if (index < 0) return;
    final item = cartItems[index];
    final updated = CartItemModel(
      id: item.id,
      product: item.product,
      quantity: quantity,
      size: item.size,
      color: item.color,
    );
    cartItems[index] = updated;
    notifyListeners();
    if (quantity <= 0) {
      await FirebaseService.removeCartItem(currentUser!.uid, itemId);
    } else {
      await FirebaseService.addOrUpdateCartItem(currentUser!.uid, updated);
    }
  }

  Future<void> removeCartItem(String itemId) async {
    if (currentUser == null) return;
    cartItems.removeWhere((item) => item.id == itemId);
    notifyListeners();
    await FirebaseService.removeCartItem(currentUser!.uid, itemId);
  }

  Future<void> toggleWishlist(ProductModel product) async {
    if (currentUser == null) return;
    final exists = wishlist.any((item) => item.id == product.id);
    if (exists) {
      wishlist.removeWhere((item) => item.id == product.id);
    } else {
      wishlist.add(product);
    }
    notifyListeners();
    await FirebaseService.toggleWishlistItem(currentUser!.uid, product, exists);
  }

  Future<String?> placeOrder(String shippingAddress) async {
    if (currentUser == null || cartItems.isEmpty) return null;
    final orderId = await FirebaseService.placeOrder(currentUser!.uid, cartItems, shippingAddress);
    orders = await FirebaseService.fetchOrders(currentUser!.uid);
    cartItems = [];
    notifyListeners();
    return orderId;
  }

  int get cartCount => cartItems.fold<int>(0, (previousValue, item) => previousValue + item.quantity);
  int get wishlistCount => wishlist.length;
  int get ordersCount => orders.length;
}
