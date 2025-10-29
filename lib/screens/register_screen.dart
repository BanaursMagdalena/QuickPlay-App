import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:first_app/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../services/user_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ageController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _hasUppercase = false;
  bool _hasDigit = false;
  bool _hasSpecialChar = false;
  bool _hasMinLength = false;

  final List<String> _selectedSports = [];
  final List<String> _sportsList = [
    'Fotbal',
    'Baschet',
    'Tenis',
    'Volei',
    'Înot',
    'Alergare',
    'Ciclism',
  ];

  File? _selectedImage;
  final _userService = UserService();

  bool isTestEmail(String email) {
    return email.endsWith('@test.com');
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      setState(() {
        _selectedImage = File(file.path);
      });
    }
  }

  void _validatePassword(String password) {
    setState(() {
      _hasMinLength = password.length >= 6;
      _hasUppercase = password.contains(RegExp(r'[A-Z]'));
      _hasDigit = password.contains(RegExp(r'\d'));
      _hasSpecialChar = password.contains(RegExp(r'[!@#\$%^&*(),.?\":{}|<>]'));
    });
  }

  Widget _buildPasswordRule(String text, bool valid) {
    return Row(
      children: [
        Icon(
          valid ? Icons.check_circle : Icons.cancel,
          color: valid ? Colors.green : Colors.red,
          size: 18,
        ),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: valid ? Colors.green : Colors.red)),
      ],
    );
  }

  void _register() async {
    final isValid = _formKey.currentState!.validate();

    if (!isValid) return;

    if (_selectedSports.length < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Selectează minim un sport")),
      );
      return;
    }

    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );
      final uid = credential.user!.uid;

      String imageUrl = '';
      if (_selectedImage != null) {
        imageUrl = await _userService.uploadProfileImage(_selectedImage!, uid);
      }

      final user = AppUser(
        uid: uid,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        age: int.parse(_ageController.text.trim()),
        description: _descriptionController.text.trim(),
        sports: _selectedSports,
        imageUrl: imageUrl,
        ratingTotal: 0,
        ratingCount: 0,
      );

      await _userService.createUser(user);

      final currentUser = FirebaseAuth.instance.currentUser;

      if (!isTestEmail(_emailController.text.trim())) {
        await currentUser!.sendEmailVerification();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Ți-am trimis un email de confirmare. Verifică inbox-ul.",
            ),
          ),
        );

        await Future.delayed(const Duration(seconds: 2));
        Navigator.pushReplacementNamed(context, '/login');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Cont creat pentru testare.")),
        );

        await Future.delayed(const Duration(seconds: 2));
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Eroare la înregistrare: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF388E3C), Color(0xFF18FFFF), Color(0xFFEA80FC)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 10,
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Creează cont',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: _pickImage,
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.grey[300],
                          backgroundImage:
                              _selectedImage != null
                                  ? FileImage(_selectedImage!)
                                  : null,
                          child:
                              _selectedImage == null
                                  ? const Icon(
                                    Icons.add_a_photo,
                                    color: Colors.white,
                                  )
                                  : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nume complet',
                        ),
                        validator:
                            (value) =>
                                value!.isEmpty ? 'Completează numele' : null,
                      ),
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator:
                            (value) =>
                                value!.isEmpty ? 'Completează emailul' : null,
                      ),

                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Parolă'),
                        onChanged: _validatePassword,
                        validator: (value) {
                          if (!_hasMinLength ||
                              !_hasUppercase ||
                              !_hasDigit ||
                              !_hasSpecialChar) {
                            return 'Parola nu îndeplinește toate cerințele';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildPasswordRule(
                            "Minim 6 caractere",
                            _hasMinLength,
                          ),
                          _buildPasswordRule(
                            "Cel puțin o literă mare",
                            _hasUppercase,
                          ),
                          _buildPasswordRule("Cel puțin o cifră", _hasDigit),
                          _buildPasswordRule(
                            "Cel puțin un caracter special (!@#...)",
                            _hasSpecialChar,
                          ),
                        ],
                      ),

                      TextFormField(
                        controller: _ageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Vârstă'),
                        validator: (value) {
                          final age = int.tryParse(value!);
                          if (age == null || age < 15) {
                            return 'Vârstă minimă: 15 ani';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: null,
                        decoration: const InputDecoration(
                          labelText: 'Alege un sport',
                        ),
                        items:
                            _sportsList.map((sport) {
                              return DropdownMenuItem(
                                value: sport,
                                child: Text(sport),
                              );
                            }).toList(),
                        onChanged: (val) {
                          if (val != null &&
                              !_selectedSports.contains(val) &&
                              _selectedSports.length < 3) {
                            setState(() {
                              _selectedSports.add(val);
                            });
                          }
                        },
                      ),
                      Wrap(
                        spacing: 8,
                        children:
                            _selectedSports
                                .map(
                                  (sport) => Chip(
                                    label: Text(sport),
                                    onDeleted:
                                        () => setState(() {
                                          _selectedSports.remove(sport);
                                        }),
                                  ),
                                )
                                .toList(),
                      ),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Descriere (opțional)',
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            110,
                            236,
                            116,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 50,
                            vertical: 15,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: const Text(
                          'Înregistrează-te',
                          style: TextStyle(fontSize: 16, color: Colors.black),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, '/login');
                        },
                        child: const Text(
                          'Ai deja cont? Autentifică-te',
                          style: TextStyle(fontSize: 16, color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
