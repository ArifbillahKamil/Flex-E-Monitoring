import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../application/auth_controller.dart';
import '../domain/app_user.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController(text: 'teknisi@flexe.demo');
  final _password = TextEditingController(text: 'flexe123');
  UserRole _demoRole = UserRole.teknisi;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      body: SoftBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => context.go('/'),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const Spacer(),
                          const BrandMark(),
                        ],
                      ),
                      const SizedBox(height: 44),
                      Text(
                        'Selamat datang\nkembali.',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Masuk untuk memantau perjalanan dan energi kendaraan Anda.',
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'COBA AKUN DEMO',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.8,
                          fontWeight: FontWeight.w800,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<UserRole>(
                          segments: const [
                            ButtonSegment(
                              value: UserRole.teknisi,
                              label: Text('Teknisi'),
                              icon: Icon(Icons.handyman_outlined),
                            ),
                            ButtonSegment(
                              value: UserRole.operator,
                              label: Text('Operator'),
                              icon: Icon(Icons.grid_view_rounded),
                            ),
                          ],
                          selected: {_demoRole},
                          onSelectionChanged: auth.isLoading
                              ? null
                              : (roles) => setState(() {
                                  _demoRole = roles.first;
                                  _email.text = _demoRole == UserRole.teknisi
                                      ? 'teknisi@flexe.demo'
                                      : 'operator@flexe.demo';
                                  _password.text = 'flexe123';
                                }),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Email',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _email,
                        enabled: !auth.isLoading,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username],
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.alternate_email_rounded),
                          hintText: 'Email internal',
                        ),
                        validator: (value) =>
                            value == null || !value.contains('@')
                            ? 'Masukkan alamat email yang valid'
                            : null,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Kata sandi',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _password,
                        enabled: !auth.isLoading,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Tampilkan kata sandi'
                                : 'Sembunyikan kata sandi',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Masukkan kata sandi'
                            : null,
                      ),
                      if (auth.failure != null) ...[
                        const SizedBox(height: 16),
                        InfoBanner(
                          message:
                              auth.failure == AuthFailure.storageUnavailable
                              ? 'Login belum tersimpan. Periksa ruang penyimpanan lalu coba lagi.'
                              : 'Email atau kata sandi salah',
                          color: AppColors.red,
                          icon: Icons.error_outline,
                        ),
                      ],
                      const SizedBox(height: 28),
                      GradientButton(
                        label: auth.isLoading ? 'Sedang masuk…' : 'Masuk',
                        icon: Icons.login_rounded,
                        onPressed: auth.isLoading
                            ? null
                            : () {
                                if (_formKey.currentState!.validate()) {
                                  ref
                                      .read(authControllerProvider.notifier)
                                      .login(_email.text, _password.text);
                                }
                              },
                      ),
                      const SizedBox(height: 24),
                      const InfoBanner(
                        message:
                            'Akun demo diisi otomatis. Kata sandi flexe123.\nPilihan role hanya mengisi akun simulasi. Akun internal dikelola oleh operator.',
                        icon: Icons.science_outlined,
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
