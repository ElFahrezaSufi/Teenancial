import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../utils/error_mapper.dart';
import '../widgets/common/auth_scaffold.dart';
import '../widgets/common/custom_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  /// Pesan generik agar formulir lupa password tidak membocorkan apakah
  /// suatu alamat email terdaftar di sistem (anti-enumerasi).
  static const String genericResetSentMessage =
      'Jika email tersebut terdaftar, tautan reset password telah dikirim. '
      'Silakan cek kotak masuk atau folder spam.';

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _goBackToLogin() {
    context.go(AppRoutes.login);
  }

  void _showGenericResetSentAndReturn() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(ForgotPasswordScreen.genericResetSentMessage),
        backgroundColor: primaryGreen,
        duration: Duration(seconds: 4),
      ),
    );
    _goBackToLogin();
  }

  Future<void> _handleResetPassword() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() => _isLoading = true);

      try {
        await context.read<AuthProvider>().sendPasswordResetEmail(
              _emailController.text,
            );

        if (!mounted) return;
        setState(() => _isLoading = false);
        _showGenericResetSentAndReturn();
      } on FirebaseAuthException catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);

        if (e.code == 'user-not-found') {
          _showGenericResetSentAndReturn();
          return;
        }

        final errorMessage = ErrorMapper.message(
          e,
          fallback: 'Terjadi kesalahan sistem. Silakan coba lagi.',
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.redAccent,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ErrorMapper.message(
                e,
                fallback: 'Terjadi kesalahan jaringan, silakan coba lagi.',
              ),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      formKey: _formKey,
      children: [
        Center(
          child: SvgPicture.asset(
            'assets/images/logo_teenancial.svg',
            height: 120,
            placeholderBuilder: (context) => const SizedBox(
              height: 120,
              child: Center(
                child: CircularProgressIndicator(
                  color: primaryGreen,
                ),
              ),
            ),
          ),
        ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Lupa Password?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: primaryGreen,
                                    fontSize: 25,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Masukkan email yang terdaftar, kami akan mengirimkan tautan untuk mengatur ulang passwordmu.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: primaryGreen,
                                    fontSize: 14,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 32),
                                CustomTextField(
                                  label: 'Email',
                                  hint: 'eg.nama@gmail.com',
                                  prefixIcon: const Icon(
                                    Icons.email_outlined,
                                    color: primaryGreen,
                                  ),
                                  keyboardType: TextInputType.emailAddress,
                                  controller: _emailController,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Email wajib diisi';
                                    }
                                    if (!value.contains('@')) {
                                      return 'Format email tidak valid';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  height: 54,
                                  child: ElevatedButton(
                                    onPressed: _isLoading
                                        ? null
                                        : _handleResetPassword,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryGreen,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: _isLoading
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              color: inputBg,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : const Text(
                                            'Kirim Tautan',
                                            style: TextStyle(
                                              color: inputBg,
                                              fontSize: 16,
                                              fontFamily: 'Inter',
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 32),
                                Center(
                                  child: Semantics(
                                    button: true,
                                    label: 'Ingat passwordmu? Masuk',
                                    child: Material(
                                      type: MaterialType.transparency,
                                      child: InkWell(
                                        onTap: _goBackToLogin,
                                        borderRadius: BorderRadius.circular(10),
                                        splashColor:
                                            primaryGreen.withValues(alpha: 0.14),
                                        highlightColor:
                                            primaryGreen.withValues(alpha: 0.06),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight: 48,
                                          ),
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            child: Center(
                                              widthFactor: 1,
                                              child: Text.rich(
                                                TextSpan(
                                                  children: [
                                                    TextSpan(
                                                      text: 'Ingat passwordmu? ',
                                                      style: TextStyle(
                                                        color: primaryGreen,
                                                        fontSize: 14,
                                                        fontFamily: 'Inter',
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    TextSpan(
                                                      text: 'Masuk',
                                                      style: TextStyle(
                                                        color: darkGreen,
                                                        fontSize: 14,
                                                        fontFamily: 'Inter',
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
      ],
    );
  }
}
