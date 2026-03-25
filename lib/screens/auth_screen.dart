import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'onboarding_screen.dart';
import 'dashboard_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _isLoading = false;
  
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Theme Colors based on Metabolic Precision
  final Color primaryColor = const Color(0xFF0056D2);
  final Color secondaryColor = const Color(0xFF5977B1);
  final Color backgroundColor = const Color(0xFFFBFAFC);
  final Color textColor = const Color(0xFF1E293B); // Dark slate
  final Color hintColor = const Color(0xFF94A3B8);
  final Color inputFillColor = const Color(0xFFF1F5F9); // Lighter gray for input

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _toggleAuthMode() {
    setState(() {
      _isLogin = !_isLogin;
    });
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();

    if (email.isEmpty || password.isEmpty || (!_isLogin && name.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, completa todos los campos requeridos.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final supabase = Supabase.instance.client;
      
      if (_isLogin) {
        // Login flow
        final AuthResponse res = await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
        
        final user = res.user;
        final session = res.session;
        
        if (user != null && session != null) {
          try {
            final url = Uri.parse('http://3.235.57.196/api/v1/profiles/${user.id}');
            final response = await http.get(
              url,
              headers: {
                'Authorization': 'Bearer ${session.accessToken}',
                'Content-Type': 'application/json',
              },
            );

            Widget nextScreen = const OnboardingScreen();
            
            if (response.statusCode == 200) {
              final data = jsonDecode(response.body);
              // Si el usuario ya tiene un objetivo ('goal') u otro campo crítico, asumimos que completó el perfil
              if (data != null && data['goal'] != null && data['goal'] != '') {
                nextScreen = const DashboardScreen();
              }
            }

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Inicio de sesión exitoso.')),
              );
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => nextScreen),
              );
            }
          } catch (e) {
            // Failsafe: Si el servidor falla al consultar el perfil, va al Onboarding por defecto.
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Inicio de sesión exitoso (Advertencia de red).')),
              );
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const OnboardingScreen()),
              );
            }
          }
        }
      } else {
        // Registration flow
        final AuthResponse res = await supabase.auth.signUp(
          email: email,
          password: password,
          data: {'full_name': name},
        );
        
        // Actualizamos la tabla perfiles generada por el Trigger
        if (res.user != null) {
          try {
            await supabase.from('profiles').update({
              // Guarda el nombre en la columna 'name'
              'name': name,
            }).eq('id', res.user!.id);
          } catch (e) {
            debugPrint('Advertencia: No se pudo actualizar profile. ¿Falta la columna name?');
          }
        }

        if (mounted) {
          if (res.session == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Registro exitoso. Revisa tu correo o desactiva "Confirm Email" en Supabase.'),
                duration: Duration(seconds: 4),
              ),
            );
            setState(() {
              _isLogin = true;
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Registro exitoso. Completa tu perfil.')),
            );
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const OnboardingScreen()),
            );
          }
        }
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error de autenticación: ${e.message}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error inesperado: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: secondaryColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String hintText,
    required TextEditingController controller,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20.0),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        style: GoogleFonts.inter(
          fontSize: 14,
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: GoogleFonts.inter(
            fontSize: 14,
            color: hintColor,
          ),
          filled: true,
          fillColor: inputFillColor,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: primaryColor, width: 1.5),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 400, // Limita el ancho del diseño en pantallas grandes
                    minHeight: constraints.maxHeight - 64, // Subtracting padding
                  ),
                  child: IntrinsicHeight(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Spacer(),
                      // Logo Placeholder
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F1FC),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset('assets/logo.png', width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (c, e, s) => Icon(Icons.science_outlined, size: 32, color: primaryColor)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // App Name
                      Text(
                        'MacroSaver',
                        style: GoogleFonts.inter(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'BIENVENIDO',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: hintColor,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 40),
                      
                      // Auth Card
                      Container(
                        padding: const EdgeInsets.all(32.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24.0),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!_isLogin) ...[
                              _buildLabel('NOMBRE COMPLETO'),
                              _buildTextField(
                                hintText: 'Ej. Juan Pérez',
                                controller: _nameController,
                              ),
                            ],
                            
                            _buildLabel('CORREO ELECTRÓNICO'),
                            _buildTextField(
                              hintText: 'nombre@ejemplo.com',
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                            ),
                            
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildLabel('CONTRASEÑA'),
                                if (_isLogin)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8.0),
                                    child: GestureDetector(
                                      onTap: () {
                                        // TODO: Forgot password
                                      },
                                      child: Text(
                                        '¿Olvidaste tu contraseña?',
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            _buildTextField(
                              hintText: '........',
                              controller: _passwordController,
                              isPassword: true,
                            ),
                            
                            const SizedBox(height: 8),
                            
                            // Action Button
                            ElevatedButton(
                              onPressed: _isLoading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: _isLoading 
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blueAccent),
                                  )
                                : Text(
                                    _isLogin ? 'Iniciar Sesión' : 'Registrarse',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                            ),
                            
                            const SizedBox(height: 24),
                            
                            // Toggle Auth Mode
                            GestureDetector(
                              onTap: _toggleAuthMode,
                              child: RichText(
                                textAlign: TextAlign.center,
                                text: TextSpan(
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: secondaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: _isLogin
                                          ? '¿No tienes cuenta? '
                                          : '¿Ya tienes cuenta? ',
                                    ),
                                    TextSpan(
                                      text: _isLogin ? 'Regístrate' : 'Inicia Sesión',
                                      style: TextStyle(
                                        color: primaryColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const Spacer(),
                      
                      // Footer Text
                      Text(
                        'LABORATORY-GRADE PERFORMANCE TRACKING',
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                          color: hintColor,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Little decorative line
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 24,
                            height: 2,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 2,
                            decoration: BoxDecoration(
                              color: primaryColor.withAlpha((0.3 * 255).round()),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
}
