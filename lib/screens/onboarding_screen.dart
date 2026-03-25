import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dashboard_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _ageController = TextEditingController();
  final _allergiesController = TextEditingController();
  
  String? _selectedGender; // constraint: "Femenino" or "Masculino"
  String? _selectedGoal; // constraint: 'Ganancia Muscular', 'Mantenimiento', 'Perdida de Grasa'
  
  bool _isLoading = false;

  final Color primaryColor = const Color(0xFF0056D2);
  final Color backgroundColor = const Color(0xFFFBFAFC);
  final Color textColor = const Color(0xFF1E293B);
  final Color subtitleColor = const Color(0xFF64748B);
  final Color hintColor = const Color(0xFF94A3B8);
  final Color inputFillColor = const Color(0xFFF1F5F9);

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor selecciona tu género.')),
      );
      return;
    }

    if (_selectedGoal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor selecciona un objetivo metabólico.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      
      if (user == null) throw Exception('No hay usuario autenticado');

      final weight = double.parse(_weightController.text);
      final height = double.parse(_heightController.text);
      final age = int.parse(_ageController.text);
      final allergies = _allergiesController.text.trim();

      final token = supabase.auth.currentSession?.accessToken;
      if (token == null) throw Exception('No hay sesión activa (token nulo)');

      final url = Uri.parse('http://3.235.57.196/api/v1/profiles/${user.id}');
      
      final body = {
        'age': age,
        'weight_kg': weight,
        'height_cm': height,
        'gender': _selectedGender,
        'goal': _selectedGoal,
        'budget_cop': 0,
        'allergies': allergies,
      };

      final response = await http.put(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Error en el servidor (HTTP ${response.statusCode}): ${response.body}');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Métricas guardadas exitosamente!')),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const DashboardScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error guardando métricas: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
          color: subtitleColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildNumberField({
    required TextEditingController controller,
    required String hint,
    required String suffix,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: GoogleFonts.inter(fontSize: 14, color: textColor, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(color: hintColor),
        suffixText: suffix,
        suffixStyle: GoogleFonts.inter(color: hintColor, fontWeight: FontWeight.w600, fontSize: 12),
        filled: true,
        fillColor: inputFillColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Requerido';
        if (double.tryParse(value) == null) return 'Inválido';
        return null;
      },
    );
  }

  Widget _buildGoalCard({
    required String title,
    required String subtitle,
    required String dbValue,
    required IconData icon,
  }) {
    final isSelected = _selectedGoal == dbValue;
    
    return GestureDetector(
      onTap: () => setState(() => _selectedGoal = dbValue),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? primaryColor : const Color(0xFFE8F1FC),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : primaryColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: subtitleColor,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle, color: primaryColor, size: 20),
          ],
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
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 450,
                  minHeight: constraints.maxHeight,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(left: 24, right: 24, bottom: 40, top: 16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // App Bar Minimalista
                        Row(
                          children: [
                            Icon(Icons.science_outlined, color: primaryColor, size: 24),
                            const SizedBox(width: 8),
                            Text(
                              'MacroSaver',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                            const Spacer(),
                            // Progress bar stub
                            Container(
                              width: 80,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    decoration: BoxDecoration(
                                      color: primaryColor,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        
                        // Titulo principal
                        Text(
                          'Hablemos de ti',
                          style: GoogleFonts.inter(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Necesitamos tus métricas base para calibrar tu precisión metabólica.',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: subtitleColor,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Fila 1: Peso y Estatura
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('PESO ACTUAL (KG)'),
                                  _buildNumberField(
                                    controller: _weightController,
                                    hint: '75',
                                    suffix: 'KG',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('ESTATURA (CM)'),
                                  _buildNumberField(
                                    controller: _heightController,
                                    hint: '180',
                                    suffix: 'CM',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        
                        // Fila 2: Edad y Género
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('EDAD'),
                                  _buildNumberField(
                                    controller: _ageController,
                                    hint: '28',
                                    suffix: '',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('GÉNERO'),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    decoration: BoxDecoration(
                                      color: inputFillColor,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: _selectedGender,
                                        hint: Text('Selecciona', style: GoogleFonts.inter(color: hintColor, fontSize: 14, fontWeight: FontWeight.w500)),
                                        isExpanded: true,
                                        icon: Icon(Icons.keyboard_arrow_down, color: subtitleColor),
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: textColor,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        onChanged: (String? newValue) {
                                          if (newValue != null) {
                                            setState(() => _selectedGender = newValue);
                                          }
                                        },
                                        items: <String>['Masculino', 'Femenino']
                                            .map<DropdownMenuItem<String>>((String value) {
                                          return DropdownMenuItem<String>(
                                            value: value,
                                            child: Text(value),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        
                        // Objetivos Section
                        _buildLabel('SELECCIONA TU OBJETIVO'),
                        _buildGoalCard(
                          title: 'Bajar Peso',
                          subtitle: 'Déficit calórico controlado.',
                          dbValue: 'Perdida de Grasa',
                          icon: Icons.trending_down,
                        ),
                        _buildGoalCard(
                          title: 'Mantener',
                          subtitle: 'Optimización metabólica.',
                          dbValue: 'Mantenimiento',
                          icon: Icons.balance,
                        ),
                        _buildGoalCard(
                          title: 'Subir Masa',
                          subtitle: 'Superávit progresivo.',
                          dbValue: 'Ganancia Muscular',
                          icon: Icons.trending_up,
                        ),
                        const SizedBox(height: 24),

                        // Alergias
                        _buildLabel('SECCIÓN DE ALERGIAS (Opcional)'),
                        TextFormField(
                          controller: _allergiesController,
                          style: GoogleFonts.inter(fontSize: 14, color: textColor),
                          decoration: InputDecoration(
                            hintText: 'Ej. Gluten, Lácteos, Ninguna',
                            hintStyle: GoogleFonts.inter(color: hintColor),
                            filled: true,
                            fillColor: inputFillColor,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 32),
                        
                        // Submit Button
                        ElevatedButton.icon(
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
                          icon: _isLoading 
                            ? const SizedBox()
                            : const Icon(Icons.calculate, size: 20),
                          label: _isLoading 
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blueAccent),
                              )
                            : Text(
                                'Calcular mi Plan TMB',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                        ),
                        
                        const SizedBox(height: 16),
                        Text(
                          'Al continuar, aceptas que MacroSaver procese tus datos biométricos según los protocolos de precisión clínica de nuestra plataforma.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: hintColor,
                            height: 1.5,
                          ),
                        ),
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
