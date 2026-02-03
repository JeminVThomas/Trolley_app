import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../auth/auth_service.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String? _errorMessage;

  Future<void> _login() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    try {
      final userCredential = await authService.signInWithEmailAndPassword(
        _emailController.text,
        _passwordController.text,
      );

      if (userCredential?.user != null) {
        final user = userCredential!.user!;
        final idTokenResult =
            await user.getIdTokenResult(true); // Force refresh

        if (!mounted) return; // Check if the widget is still in the tree

        if (idTokenResult.claims?['admin'] == true) {
          final storeId = idTokenResult.claims?['storeId'];
          if (storeId != null) {
            // Navigate to admin home, passing the storeId
            context.go('/admin/home', extra: {'storeId': storeId});
          } else {
            setState(() {
              _errorMessage = 'Admin user does not have a store ID.';
            });
            await authService.signOut(); // Sign out invalid admin
          }
        } else {
          setState(() {
            _errorMessage = 'You are not authorized to access the admin panel.';
          });
          await authService.signOut(); // Sign out non-admin user
        }
      } else {
        setState(() {
          _errorMessage = 'Login failed. Please check your email and password.';
        });
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = e.message;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'An unexpected error occurred.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Login'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _login,
              child: const Text('Login'),
            ),
          ],
        ),
      ),
    );
  }
}
