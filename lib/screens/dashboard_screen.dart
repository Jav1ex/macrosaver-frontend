import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_screen.dart';
import '../widgets/profile_settings_modal.dart';
import 'registro_screen.dart';
import 'presupuesto_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  String _userName = 'Usuario';
  Map<String, dynamic>? _summaryData;
  String? _errorMessage;

  final Color primaryColor = const Color(0xFF0056D2);
  final Color backgroundColor = const Color(0xFFF8FAFC);
  final Color textColor = const Color(0xFF1E293B);
  final Color subtitleColor = const Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      final session = supabase.auth.currentSession;
      
      if (user == null || session == null) {
        throw Exception('No hay sesión activa.');
      }
      
      // Intentar sacar el nombre real o por defecto
      final metadata = user.userMetadata;
      if (metadata != null && metadata['full_name'] != null && metadata['full_name'].toString().isNotEmpty) {
        _userName = metadata['full_name'].toString().split(' ').first;
      }

      final String today = DateTime.now().toIso8601String().split('T')[0];
      final url = Uri.parse('http://3.235.57.196/api/v1/daily_logs/summary/${user.id}?target_date=$today');
      
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _summaryData = data;
          _isLoading = false;
        });
      } else {
        throw Exception('Error del servidor al obtener resumen: HTTP ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Lighter background outside the "phone"
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Scaffold(
            backgroundColor: backgroundColor,
            // Minimalist AppBar
            appBar: AppBar(
              backgroundColor: backgroundColor,
              elevation: 0,
              title: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.asset('assets/logo.png', width: 28, height: 28, fit: BoxFit.cover, errorBuilder: (c, e, s) => Icon(Icons.science_outlined, color: primaryColor, size: 28)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'MacroSaver',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.settings, color: subtitleColor),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => const ProfileSettingsModal(),
                    ).then((_) {
                      setState(() => _isLoading = true);
                      _loadDashboardData();
                    });
                  },
                ),
                IconButton(
                  icon: Icon(Icons.logout, color: subtitleColor),
                  onPressed: _logout,
                ),
              ],
            ),
            body: _isLoading 
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? _buildErrorState()
                    : _buildDashboardContent(),
                    
            // Bottom Navigation Bar similar al diseño
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  )
                ]
              ),
              child: BottomNavigationBar(
                backgroundColor: Colors.white,
                elevation: 0,
                selectedItemColor: primaryColor,
                unselectedItemColor: subtitleColor,
                selectedLabelStyle: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700),
                unselectedLabelStyle: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600),
                onTap: (index) {
                  if (index == 1) {
                    Navigator.of(context).pushReplacement(
                      PageRouteBuilder(
                        pageBuilder: (context, a1, a2) => const RegistroScreen(),
                        transitionDuration: Duration.zero,
                        reverseTransitionDuration: Duration.zero,
                      ),
                    );
                  } else if (index == 2) {
                    Navigator.of(context).pushReplacement(
                      PageRouteBuilder(
                        pageBuilder: (context, a1, a2) => const PresupuestoScreen(),
                        transitionDuration: Duration.zero,
                        reverseTransitionDuration: Duration.zero,
                      ),
                    );
                  }
                },
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.grid_view_rounded),
                    label: 'DASHBOARD',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.add_circle_outline),
                    label: 'REGISTRO',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.account_balance_wallet_outlined),
                    label: 'PRESUPUESTO',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning_amber_rounded, size: 48, color: Colors.orange),
            const SizedBox(height: 16),
            Text(
              'Hubo un problema al cargar tu resumen diario.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 16, color: textColor, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Unknown Error',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 12, color: subtitleColor),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _loadDashboardData();
              },
              child: const Text('Reintentar'),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardContent() {
    // Manejo seguro por si algunos valores vienen truncados temporalmente en el primer render
    final consumedProt = (_summaryData?['consumed_protein'] as num?)?.toDouble() ?? 0;
    final targetProt = (_summaryData?['target_protein'] as num?)?.toDouble() ?? 1; // avoid division by 0
    final remainingProt = (_summaryData?['remaining_protein'] as num?)?.toDouble() ?? (targetProt - consumedProt);
    
    final consumedCal = (_summaryData?['consumed_calories'] as num?)?.toDouble() ?? 0;
    final targetCal = (_summaryData?['target_calories'] as num?)?.toDouble() ?? 1;
    final remainingCal = (_summaryData?['remaining_calories'] as num?)?.toDouble() ?? (targetCal - consumedCal);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Text(
            'RESUMEN DIARIO',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: primaryColor,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '¡Hola, $_userName!',
            style: GoogleFonts.inter(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 24),

          // Tarjeta de Proteína (Círculo)
          Container(
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 8))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PROTEÍNA',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: subtitleColor,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: SizedBox(
                    width: 180,
                    height: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 180,
                          height: 180,
                          child: CustomPaint(
                            painter: CircleProgressPainter(
                              progress: (consumedProt / (targetProt == 0 ? 1 : targetProt)).clamp(0.0, 1.0),
                              trackColor: const Color(0xFFE2E8F0),
                              progressColor: primaryColor,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              consumedProt.toInt().toString(),
                              style: GoogleFonts.inter(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                height: 1.1,
                              ),
                            ),
                            Text(
                              'GRAMOS',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: subtitleColor,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        Text('META', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: subtitleColor)),
                        const SizedBox(height: 4),
                        Text('${targetProt.toInt()}g', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: textColor)),
                      ],
                    ),
                    Column(
                      children: [
                        Text('FALTAN', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: subtitleColor)),
                        const SizedBox(height: 4),
                        Text('${remainingProt.toInt().clamp(0, 999)}g', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: primaryColor)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Tarjeta de Calorías (Barra horizontal)
          Container(
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 8))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BALANCE ENERGÉTICO',
                  style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: subtitleColor, letterSpacing: 1.0),
                ),
                const SizedBox(height: 4),
                Text(
                  'Calorías',
                  style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: textColor),
                ),
                const SizedBox(height: 24),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('CONSUMIDO VS META TMB', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: subtitleColor)),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.inter(color: subtitleColor, fontSize: 12, fontWeight: FontWeight.w500),
                        children: [
                          TextSpan(text: '${consumedCal.toInt()} ', style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w800)),
                          TextSpan(text: '/ ${targetCal.toInt()} kcal'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                
                // Barra de progreso horizontal
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final progress = (consumedCal / (targetCal == 0 ? 1 : targetCal)).clamp(0.0, 1.0);
                    return Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: width * progress,
                            decoration: BoxDecoration(
                              color: primaryColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                ),
                const SizedBox(height: 24),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('RESTANTES', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: subtitleColor)),
                        const SizedBox(height: 4),
                        Text('${remainingCal.toInt().clamp(0, 9999)}', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: primaryColor)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ACTIVIDAD', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: subtitleColor)),
                        const SizedBox(height: 4),
                        Text('+0', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: textColor)),
                      ],
                    ),
                  ],
                )
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Botones de Acción
          // Botón Azul
          Container(
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: primaryColor.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.of(context).pushReplacement(
                    PageRouteBuilder(
                      pageBuilder: (context, a1, a2) => const RegistroScreen(),
                      transitionDuration: Duration.zero,
                      reverseTransitionDuration: Duration.zero,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Registrar Alimento', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                          const SizedBox(height: 4),
                          Text('Escanea o busca ingredientes', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400, color: Colors.white.withOpacity(0.8))),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: Icon(Icons.add, color: primaryColor, size: 20),
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Botón Blanco
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.of(context).pushReplacement(
                    PageRouteBuilder(
                      pageBuilder: (context, a1, a2) => const PresupuestoScreen(),
                      transitionDuration: Duration.zero,
                      reverseTransitionDuration: Duration.zero,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Planear con Presupuesto', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: textColor)),
                          const SizedBox(height: 4),
                          Text('Optimiza tu compra semanal', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400, color: subtitleColor)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: primaryColor, borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: 20),
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// Pintor personalizado para el progreso de proteína con bordes redondeados
class CircleProgressPainter extends CustomPainter {
  final double progress; // 0.0 to 1.0
  final Color trackColor;
  final Color progressColor;

  CircleProgressPainter({required this.progress, required this.trackColor, required this.progressColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
      
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    // Dibujar el fondo completo
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0, // Start from top
      2 * 3.14159,
      false,
      trackPaint,
    );

    // Dibujar el progreso (-90 grados o -pi/2 para empezar arriba)
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2,
      2 * 3.14159 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CircleProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
           oldDelegate.trackColor != trackColor ||
           oldDelegate.progressColor != progressColor;
  }
}
