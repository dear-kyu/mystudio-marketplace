import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/users.dart';
import 'home_page.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() {
    return _LoginPageState();
  }
}

class _LoginPageState extends State<LoginPage> {
  static const Color primaryColor = Color(0xFFFF6B4A);

  bool isPassworHidden = true;
  bool isSubmitting = false;

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  String getPasswordButtonText() {
    if (isPassworHidden == true) {
      return 'Show';
    } else {
      return 'Hide';
    }
  }

  bool isValidEmail(String email) {
    if (email.contains('@') && email.contains('.')) {
      return true;
    } else {
      return false;
    }
  }

  bool isValidPassword(String password) {
    bool hasLetter = false;
    bool hasNumber = false;

    for (int i = 0; i < password.length; i++) {
      if (password[i].contains(RegExp(r'[a-zA-Z]'))) {
        hasLetter = true;
      }

      if (password[i].contains(RegExp(r'[0-9]'))) {
        hasNumber = true;
      }
    }

    if (password.length >= 8 && hasLetter == true && hasNumber == true) {
      return true;
    } else {
      return false;
    }
  }

  Map<String, dynamic> extractUserMap(DocumentSnapshot doc) {
    if (doc.exists == false) {
      return {};
    }

    dynamic rawData = doc.data();
    if (rawData == null) {
      return {};
    }

    if (rawData is Map<String, dynamic>) {
      return rawData;
    }

    if (rawData is Map) {
      Map<String, dynamic> convertedMap = {};
      rawData.forEach((dynamic key, dynamic value) {
        convertedMap[key.toString()] = value;
      });
      return convertedMap;
    }

    return {};
  }

  void showSnackBarMessage(String message, {bool isFloating = false}) {
    if (mounted == false) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: isFloating == true
            ? SnackBarBehavior.floating
            : SnackBarBehavior.fixed,
      ),
    );
  }

  Future<void> login() async {
    if (isSubmitting == true) {
      return;
    }

    String email = emailController.text.trim();
    String password = passwordController.text;

    if (email == '') {
      showSnackBarMessage('Please enter your email address');
    } else if (isValidEmail(email) == false) {
      showSnackBarMessage('Please enter a valid email address');
    } else if (password == '') {
      showSnackBarMessage('Please enter your password');
    } else if (isValidPassword(password) == false) {
      showSnackBarMessage(
        'Password must be at least 8 characters and contain letters and numbers',
      );
    } else {
      setState(() {
        isSubmitting = true;
      });

      try {
        UserCredential credential =
            await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        dynamic signedInUser = credential.user;
        if (signedInUser == null) {
          if (mounted == true) {
            setState(() {
              isSubmitting = false;
            });
          }
          showSnackBarMessage('Akun tidak ditemukan.');
          return;
        }

        String userId = signedInUser.uid.toString();

        DocumentSnapshot userDoc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(userId)
                .get();

        Map<String, dynamic> userData = extractUserMap(userDoc);
        if (userData.isNotEmpty == true) {
          AppUser loggedInUser = AppUser.fromMap(userData, userId);

          if (loggedInUser.accountStatus == AccountStatus.SUSPENDED) {
            await FirebaseAuth.instance.signOut();
            if (mounted == true) {
              setState(() {
                isSubmitting = false;
              });
            }
            showSnackBarMessage('Akun kamu sedang dinonaktifkan.');
            return;
          }
        }

        if (mounted == true) {
          setState(() {
            isSubmitting = false;
          });
        }

        showSnackBarMessage(
          'Login berhasil! Selamat datang di MyStudio',
          isFloating: true,
        );

        if (mounted == false) {
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomePage()),
        );
      } on FirebaseAuthException catch (error) {
        String message = 'Login gagal. Silakan coba lagi.';

        if (error.code == 'invalid-credential') {
          message = 'Email atau password salah.';
        } else if (error.code == 'user-not-found') {
          message = 'Akun tidak ditemukan.';
        } else if (error.code == 'wrong-password') {
          message = 'Password yang kamu masukkan salah.';
        } else if (error.code == 'invalid-email') {
          message = 'Format email tidak valid.';
        }

        if (mounted == true) {
          setState(() {
            isSubmitting = false;
          });
        }

        showSnackBarMessage(message);
      } catch (error) {
        if (mounted == true) {
          setState(() {
            isSubmitting = false;
          });
        }

        showSnackBarMessage('Terjadi kesalahan saat memuat profil akun.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F2),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.arrow_back, size: 18),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SAVE YOUR BOOKING',
                          style: TextStyle(fontSize: 8, letterSpacing: 1.4),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Log in',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2B2B2B),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'M\nS',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Your studio is almost yours.',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Log in or create an account to secure the temporary hold and continue to payment.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'EMAIL ADDRESS',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: 'Enter your email',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'PASSWORD',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passwordController,
                  obscureText: isPassworHidden,
                  decoration: InputDecoration(
                    hintText: 'Enter your password',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    suffixIcon: TextButton(
                      onPressed: () {
                        setState(() {
                          if (isPassworHidden == true) {
                            isPassworHidden = false;
                          } else {
                            isPassworHidden = true;
                          }
                        });
                      },
                      child: Text(
                        getPasswordButtonText(),
                        style: const TextStyle(
                          color: primaryColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {},
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(color: primaryColor, fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isSubmitting == true ? null : login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(isSubmitting == true ? 'Logging in...' : 'Log in'),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_ios, size: 12),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Center(
                  child: Text(
                    'or',
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterPage(),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black,
                      side: const BorderSide(color: Colors.black),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Create a new account'),
                  ),
                ),
                const SizedBox(height: 16),
                const Center(
                  child: Text(
                    'By continuing, you agree to MyStudio\'s booking terms.',
                    style: TextStyle(fontSize: 9, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}