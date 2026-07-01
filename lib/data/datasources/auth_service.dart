import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Daftar kategori default untuk user baru beserta iconKey-nya
  static const List<Map<String, String>> _defaultCategories = [
    {'name': 'Makanan', 'iconKey': 'restaurant'},
    {'name': 'Minuman', 'iconKey': 'local_drink'},
    {'name': 'Transportasi', 'iconKey': 'directions_car'},
    {'name': 'Belanja', 'iconKey': 'shopping_bag'},
    {'name': 'Hiburan', 'iconKey': 'theater_comedy'},
    {'name': 'Tagihan', 'iconKey': 'receipt'},
    {'name': 'Kesehatan', 'iconKey': 'medical_services'},
    {'name': 'Pendidikan', 'iconKey': 'school'},
    {'name': 'Lain-lain', 'iconKey': 'category'},
  ];

  // Stream untuk memantau perubahan status login
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Mendapatkan user saat ini
  User? get currentUser => _auth.currentUser;

  // Register dengan email dan password
  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
  }) async {
    // Langkah 1: Buat akun di Firebase Auth
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Langkah 2: Update display name (tidak mempengaruhi login jika gagal)
    try {
      await credential.user!.updateDisplayName(name);
    } catch (_) {}

    // Langkah 3: Inisialisasi data Firestore (jalan di background, tidak memblokir login)
    // Jika Firestore gagal (misal: rules belum diset), user tetap berhasil register & login
    _initializeNewUser(credential.user!.uid, name, email).catchError((e) {
      // Error Firestore tidak menggagalkan register — data bisa dibuat ulang nanti
    });

    return credential;
  }

  // Login dengan email dan password
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Inisialisasi data user baru di Firestore
  Future<void> _initializeNewUser(String uid, String name, String email) async {
    final userRef = _firestore.collection('users').doc(uid);

    // Buat dokumen profil user
    await userRef.set({
      'name': name,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Buat kategori-kategori default secara batch
    final batch = _firestore.batch();
    for (final cat in _defaultCategories) {
      final categoryRef = userRef.collection('categories').doc();
      batch.set(categoryRef, {
        'name': cat['name'],
        'iconKey': cat['iconKey'],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
