import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:alertzone/service/auth_service.dart';

import '../components/max_width_container_web.dart';
import '../components/theme_selector.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _loading = false;
  String? _errorMessage;

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _switchMode(bool register) {
    if (_isRegisterMode == register) return;
    setState(() {
      _isRegisterMode = register;
      _errorMessage = null;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _submitEmailForm() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _loading = true);

    final AuthResult result = _isRegisterMode
        ? await _authService.registerWithEmailAndPassword(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          )
        : await _authService.signInWithEmailAndPassword(
            email: _emailController.text,
            password: _passwordController.text,
          );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.isSuccess) {
      context.goNamed('home');
    } else {
      final msg = result.errorMessage ??
          (_isRegisterMode
              ? 'Não foi possível concluir o cadastro.'
              : 'Não foi possível fazer login.');
      setState(() => _errorMessage = msg);
      _showMessage(msg);
    }
  }

  Future<void> _signInGoogle() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    final AuthResult result = await _authService.signInWithGoogleDetailed();
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.isSuccess) {
      context.goNamed('home');
    } else {
      final msg = result.diagnosticErrorMessage ??
          'Falha ao fazer login com Google. Tente novamente!';
      setState(() => _errorMessage = msg);
      _showMessage(msg);
    }
  }

  Future<void> _signInApple() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    final User? user = await _authService.signInWithApple();
    if (!mounted) return;
    setState(() => _loading = false);

    if (user != null) {
      context.goNamed('home');
    } else {
      const msg = 'Login com Apple indisponível no momento.';
      setState(() => _errorMessage = msg);
      _showMessage(msg);
    }
  }

  IconData _themeIcon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode_outlined;
      case ThemeMode.dark:
        return Icons.dark_mode_outlined;
      case ThemeMode.system:
        return Icons.brightness_auto;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final Color headerBg = isDark ? const Color(0xFF1A2742) : AppColors.primary500;
    final double bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Title(
      title: 'Alert Zone - ${_isRegisterMode ? 'Cadastro' : 'Login'}',
      color: AppColors.primary500,
      child: Scaffold(
        backgroundColor: headerBg,
        body: Stack(
          children: [
            SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  SafeArea(
                    bottom: false,
                    child: SizedBox(
                      height: 170,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          Positioned(
                            top: 8,
                            right: 12,
                            child: AnimatedBuilder(
                              animation: themeController,
                              builder: (context, _) {
                                return IconButton(
                                  tooltip: 'Alterar tema (Sistema / Claro / Escuro)',
                                  icon: Icon(
                                    _themeIcon(themeController.themeMode),
                                    color: Colors.white,
                                  ),
                                  onPressed: () => showThemePickerSheet(context),
                                );
                              },
                            ),
                          ),
                          Center(
                            child: InkWell(
                              onTap: () {
                                final String currentRoute =
                                    GoRouter.of(context).state.matchedLocation;
                                if (currentRoute != '/home') {
                                  context.go('/home');
                                }
                              },
                              child: Image.asset(
                                'assets/images/splash-logo.png',
                                height: 112,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.of(context).size.height - 170,
                    ),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(64),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      bottom: true,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24.0,
                          28.0,
                          24.0,
                          28.0 + bottomInset,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            MaxWidthContainerWeb(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SegmentedButton<bool>(
                                    segments: const [
                                      ButtonSegment<bool>(
                                        value: false,
                                        label: Text('Entrar'),
                                        icon: Icon(Icons.login, size: 18),
                                      ),
                                      ButtonSegment<bool>(
                                        value: true,
                                        label: Text('Criar conta'),
                                        icon: Icon(Icons.person_add_outlined, size: 18),
                                      ),
                                    ],
                                    selected: {_isRegisterMode},
                                    onSelectionChanged: (sel) {
                                      if (sel.isNotEmpty) {
                                        _switchMode(sel.first);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 22),
                                  if (_errorMessage != null) ...[
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: colorScheme.errorContainer,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.error_outline,
                                            color: colorScheme.onErrorContainer,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _errorMessage!,
                                              style: TextStyle(
                                                color: colorScheme.onErrorContainer,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                  Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        if (_isRegisterMode) ...[
                                          TextFormField(
                                            controller: _nameController,
                                            textCapitalization:
                                                TextCapitalization.words,
                                            textInputAction: TextInputAction.next,
                                            decoration: const InputDecoration(
                                              labelText: 'Nome completo',
                                              prefixIcon: Icon(Icons.person_outline),
                                              border: OutlineInputBorder(),
                                            ),
                                            validator: (value) {
                                              final v = (value ?? '').trim();
                                              if (v.isEmpty) {
                                                return 'Informe seu nome.';
                                              }
                                              if (v.length < 2) {
                                                return 'O nome deve ter ao menos 2 caracteres.';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 14),
                                        ],
                                        TextFormField(
                                          controller: _emailController,
                                          keyboardType: TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          autofillHints: const [AutofillHints.email],
                                          decoration: const InputDecoration(
                                            labelText: 'E-mail',
                                            prefixIcon: Icon(Icons.email_outlined),
                                            border: OutlineInputBorder(),
                                          ),
                                          validator: (value) {
                                            final v = (value ?? '').trim();
                                            if (v.isEmpty) {
                                              return 'Informe seu e-mail.';
                                            }
                                            if (!_emailRegex.hasMatch(v)) {
                                              return 'Informe um e-mail válido.';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 14),
                                        TextFormField(
                                          controller: _passwordController,
                                          obscureText: _obscurePassword,
                                          textInputAction: _isRegisterMode
                                              ? TextInputAction.next
                                              : TextInputAction.done,
                                          onFieldSubmitted: (_) {
                                            if (!_isRegisterMode && !_loading) {
                                              _submitEmailForm();
                                            }
                                          },
                                          decoration: InputDecoration(
                                            labelText: 'Senha',
                                            prefixIcon: const Icon(Icons.lock_outline),
                                            border: const OutlineInputBorder(),
                                            suffixIcon: IconButton(
                                              tooltip: _obscurePassword
                                                  ? 'Mostrar senha'
                                                  : 'Ocultar senha',
                                              icon: Icon(
                                                _obscurePassword
                                                    ? Icons.visibility_outlined
                                                    : Icons.visibility_off_outlined,
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  _obscurePassword = !_obscurePassword;
                                                });
                                              },
                                            ),
                                          ),
                                          validator: (value) {
                                            final v = value ?? '';
                                            if (v.isEmpty) {
                                              return 'Informe sua senha.';
                                            }
                                            if (v.length < 6) {
                                              return 'A senha deve conter no mínimo 6 caracteres.';
                                            }
                                            return null;
                                          },
                                        ),
                                        if (_isRegisterMode) ...[
                                          const SizedBox(height: 14),
                                          TextFormField(
                                            controller: _confirmPasswordController,
                                            obscureText: _obscureConfirmPassword,
                                            textInputAction: TextInputAction.done,
                                            onFieldSubmitted: (_) {
                                              if (!_loading) {
                                                _submitEmailForm();
                                              }
                                            },
                                            decoration: InputDecoration(
                                              labelText: 'Confirmar senha',
                                              prefixIcon:
                                                  const Icon(Icons.lock_reset_outlined),
                                              border: const OutlineInputBorder(),
                                              suffixIcon: IconButton(
                                                tooltip: _obscureConfirmPassword
                                                    ? 'Mostrar senha'
                                                    : 'Ocultar senha',
                                                icon: Icon(
                                                  _obscureConfirmPassword
                                                      ? Icons.visibility_outlined
                                                      : Icons.visibility_off_outlined,
                                                ),
                                                onPressed: () {
                                                  setState(() {
                                                    _obscureConfirmPassword =
                                                        !_obscureConfirmPassword;
                                                  });
                                                },
                                              ),
                                            ),
                                            validator: (value) {
                                              if ((value ?? '').isEmpty) {
                                                return 'Confirme sua senha.';
                                              }
                                              if (value != _passwordController.text) {
                                                return 'As senhas não coincidem.';
                                              }
                                              return null;
                                            },
                                          ),
                                        ],
                                        const SizedBox(height: 18),
                                        ElevatedButton(
                                          onPressed: _loading ? null : _submitEmailForm,
                                          style: ElevatedButton.styleFrom(
                                            foregroundColor: Colors.white,
                                            backgroundColor: AppColors.primary500,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 15,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                          ),
                                          child: Text(
                                            _isRegisterMode ? 'CRIAR CONTA' : 'ENTRAR',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  Row(
                                    children: [
                                      const Expanded(child: Divider(thickness: 1)),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Text(
                                          'ou continue com',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      const Expanded(child: Divider(thickness: 1)),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  ElevatedButton(
                                    onPressed: _loading ? null : _signInGoogle,
                                    style: ElevatedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      backgroundColor: AppColors.primary500,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                        horizontal: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        _iconSvg('assets/images/google_logo.svg'),
                                        const Text(
                                          'GOOGLE',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 34),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: _loading ? null : _signInApple,
                                    style: ElevatedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      backgroundColor: AppColors.primary500,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                        horizontal: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        _iconSvg('assets/images/apple_logo.svg'),
                                        const Text(
                                          'APPLE',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 34),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  OutlinedButton(
                                    onPressed: _loading
                                        ? null
                                        : () async {
                                            setState(() {
                                              _loading = true;
                                              _errorMessage = null;
                                            });
                                            await _authService.signInAnonymously();
                                            if (!mounted) return;
                                            setState(() => _loading = false);
                                            context.goNamed('home');
                                          },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: colorScheme.primary,
                                      side: BorderSide(color: colorScheme.primary),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 15,
                                        horizontal: 15,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Row(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        SizedBox(width: 24),
                                        Text(
                                          'CONTINUAR SEM LOGIN',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Icon(Icons.arrow_forward, size: 22),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    'AlertZone é um mapa colaborativo para registrar e visualizar ocorrências de segurança, áreas de risco e incidentes em linhas de ônibus.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Center(
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 4,
                                      children: [
                                        TextButton.icon(
                                          onPressed: () =>
                                              context.pushNamed('privacy'),
                                          icon: const Icon(
                                            Icons.privacy_tip_outlined,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Política de Privacidade',
                                          ),
                                        ),
                                        TextButton.icon(
                                          onPressed: () =>
                                              context.pushNamed('terms'),
                                          icon: const Icon(
                                            Icons.description_outlined,
                                            size: 16,
                                          ),
                                          label: const Text('Termos de Uso'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_loading)
              Container(
                color: Colors.black54,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _iconSvg(String path) {
    return Container(
      padding: const EdgeInsets.all(6.0),
      margin: const EdgeInsets.only(left: 4),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(6)),
      ),
      child: SvgPicture.asset(path, height: 22),
    );
  }
}
