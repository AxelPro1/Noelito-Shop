import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../domain/auth_controller.dart';

class CustomerAuthScreen extends StatefulWidget {
  final AuthController authController;
  final VoidCallback? onSuccess;
  final bool showCloseButton;
  final bool initialRegisterMode;

  const CustomerAuthScreen({
    super.key,
    required this.authController,
    this.onSuccess,
    this.showCloseButton = true,
    this.initialRegisterMode = false,
  });

  /// Verifica si el usuario ya tiene sesión en Supabase.
  /// Si no, abre esta pantalla en modo registro o inicio de sesión.
  static Future<bool> requireAuth(
    BuildContext context, {
    bool initialRegisterMode = false,
  }) async {
    if (!SupabaseConfig.isConfigured) return true;
    if (Supabase.instance.client.auth.currentUser != null) return true;

    final controller = AuthController()..initialize();
    try {
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (routeContext) => CustomerAuthScreen(
            authController: controller,
            showCloseButton: true,
            initialRegisterMode: initialRegisterMode,
            onSuccess: () => Navigator.of(routeContext).pop(true),
          ),
        ),
      );
      return result == true ||
          Supabase.instance.client.auth.currentUser != null;
    } finally {
      controller.dispose();
    }
  }

  @override
  State<CustomerAuthScreen> createState() => _CustomerAuthScreenState();
}

class _CustomerAuthScreenState extends State<CustomerAuthScreen> {
  static const Color _bgCanvas = Color(0xFF08090C);
  static const Color _bgCard = Color(0xFF12141C);
  static const Color _bgElevated = Color(0xFF1A1D28);
  static const Color _accentVolt = Color(0xFFD4FF00);
  static const Color _textDark = Color(0xFF090A0E);
  static const Color _textMuted = Color(0xFF8C92A4);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late bool _isRegisterMode;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _isRegisterMode = widget.initialRegisterMode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleTap() async {
    final ok = await widget.authController.signInWithGoogle(
      isRegisterMode: _isRegisterMode,
    );
    if (ok && mounted) {
      widget.onSuccess?.call();
    }
  }

  Future<void> _handleEmailSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final bool ok;
    if (_isRegisterMode) {
      ok = await widget.authController.signUpWithEmail(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      ok = await widget.authController.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    if (ok && mounted) {
      widget.onSuccess?.call();
    }
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _textMuted, fontSize: 14),
      prefixIcon: Icon(icon, color: _textMuted, size: 19),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _bgCanvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _accentVolt, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.authController,
      builder: (context, _) {
        final ctrl = widget.authController;

        return Scaffold(
          backgroundColor: _bgCanvas,
          body: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: _bgCard,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: _accentVolt,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.bolt_rounded,
                                      color: _textDark,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'NOELITO SHOP // ACCESO',
                                          style: TextStyle(
                                            color: _accentVolt,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.8,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _isRegisterMode
                                              ? 'Crea tu cuenta nueva'
                                              : 'Inicia sesión',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _isRegisterMode
                                    ? 'Regístrate primero con tu cuenta de Gmail o correo para poder comprar y subir comprobantes QR.'
                                    : 'Solo usuarios ya registrados pueden iniciar sesión. Si aún no tienes cuenta, regístrate primero.',
                                style: const TextStyle(
                                  color: _textMuted,
                                  fontSize: 12.5,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Selector Iniciar Sesión / Crear Cuenta
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: _bgCanvas,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(
                                            () => _isRegisterMode = false,
                                          );
                                          ctrl.clearMessages();
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: !_isRegisterMode
                                                ? _bgElevated
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            'INICIAR SESIÓN',
                                            style: TextStyle(
                                              color: !_isRegisterMode
                                                  ? _accentVolt
                                                  : _textMuted,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(
                                            () => _isRegisterMode = true,
                                          );
                                          ctrl.clearMessages();
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _isRegisterMode
                                                ? _bgElevated
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            'CREAR CUENTA',
                                            style: TextStyle(
                                              color: _isRegisterMode
                                                  ? _accentVolt
                                                  : _textMuted,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),

                              if (ctrl.errorMessage != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.redAccent.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    ctrl.errorMessage!,
                                    style: const TextStyle(
                                      color: Color(0xFFFFB4B4),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              if (ctrl.infoMessage != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.greenAccent.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.greenAccent.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    ctrl.infoMessage!,
                                    style: const TextStyle(
                                      color: Color(0xFFA7F3D0),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Botón Google Sign-In nativo
                              SizedBox(
                                height: 50,
                                child: ElevatedButton.icon(
                                  onPressed: ctrl.isLoading
                                      ? null
                                      : _handleGoogleTap,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _accentVolt,
                                    foregroundColor: _textDark,
                                    shape: const StadiumBorder(),
                                    elevation: 0,
                                  ),
                                  icon: const Icon(
                                    Icons.g_mobiledata_rounded,
                                    size: 28,
                                  ),
                                  label: Text(
                                    ctrl.isLoading
                                        ? 'VERIFICANDO...'
                                        : (_isRegisterMode
                                              ? 'REGISTRARME CON GOOGLE'
                                              : 'INGRESAR CON GOOGLE'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: Colors.white.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      'O CON TU CORREO',
                                      style: TextStyle(
                                        color: _textMuted,
                                        fontSize: 10,
                                        letterSpacing: 1.4,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: Colors.white.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              if (_isRegisterMode) ...[
                                TextFormField(
                                  controller: _nameController,
                                  style: const TextStyle(color: Colors.white),
                                  textCapitalization: TextCapitalization.words,
                                  decoration: _inputDecoration(
                                    hint: 'Nombre completo',
                                    icon: Icons.person_outline_rounded,
                                  ),
                                  validator: (val) {
                                    if (!_isRegisterMode) return null;
                                    if (val == null || val.trim().length < 2) {
                                      return 'Ingresa tu nombre completo';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                              ],

                              TextFormField(
                                controller: _emailController,
                                style: const TextStyle(color: Colors.white),
                                keyboardType: TextInputType.emailAddress,
                                autocorrect: false,
                                decoration: _inputDecoration(
                                  hint: 'correo@ejemplo.com',
                                  icon: Icons.mail_outline_rounded,
                                ),
                                validator: (val) {
                                  if (val == null || !val.contains('@')) {
                                    return 'Ingresa un correo válido';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),

                              TextFormField(
                                controller: _passwordController,
                                style: const TextStyle(color: Colors.white),
                                obscureText: _obscurePassword,
                                decoration: _inputDecoration(
                                  hint: 'Contraseña (mín. 6 caracteres)',
                                  icon: Icons.lock_outline_rounded,
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: _textMuted,
                                      size: 19,
                                    ),
                                  ),
                                ),
                                validator: (val) {
                                  if (val == null || val.length < 6) {
                                    return 'Mínimo 6 caracteres';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 18),

                              SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  onPressed: ctrl.isLoading
                                      ? null
                                      : _handleEmailSubmit,
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: _bgElevated,
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    ctrl.isLoading
                                        ? 'VERIFICANDO...'
                                        : (_isRegisterMode
                                              ? 'CREAR CUENTA Y CONTINUAR'
                                              : 'INGRESAR Y CONTINUAR'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                if (widget.showCloseButton)
                  Positioned(
                    top: 12,
                    right: 16,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: IconButton.styleFrom(
                        backgroundColor: _bgCard,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 22),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
