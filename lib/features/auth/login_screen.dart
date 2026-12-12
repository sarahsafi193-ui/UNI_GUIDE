import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/models.dart';
import '../../core/data/providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _id = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.student;
  bool _obscure = true;
  String? _error;

  static const _demo = {
    UserRole.student: [('20241005', 'محمد سامي الزعبي'), ('20231008', 'لمى عماد الحسن')],
    UserRole.doctor: [('EMP-1002', 'د. رنا الخطيب'), ('EMP-1001', 'د. سامر الحلبي')],
    UserRole.teachingAssistant: [('EMP-2001', 'م. أحمد ديب'), ('EMP-2002', 'م. سلمى قباني')],
  };

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final error = ref.read(authProvider.notifier).login(_role, _id.text, _password.text);
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final isStudent = _role == UserRole.student;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _LoginHeader(),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('تسجيل الدخول', style: context.text.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'اختر صفتك ثم أدخل بياناتك الجامعية',
                    style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SegmentedButton<UserRole>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: UserRole.student, label: Text('طالب'), icon: Icon(Icons.school_outlined)),
                      ButtonSegment(value: UserRole.doctor, label: Text('دكتور'), icon: Icon(Icons.person_outline)),
                      ButtonSegment(
                        value: UserRole.teachingAssistant,
                        label: Text('معيد'),
                        icon: Icon(Icons.science_outlined),
                      ),
                    ],
                    selected: {_role},
                    onSelectionChanged: (s) => setState(() {
                      _role = s.first;
                      _error = null;
                      _id.clear();
                    }),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: _id,
                    keyboardType: isStudent ? TextInputType.number : TextInputType.text,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: isStudent ? 'الرقم الجامعي' : 'الرقم الوظيفي',
                      hintText: isStudent ? '20241005' : 'EMP-1002',
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    textDirection: TextDirection.ltr,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(_error!, style: context.text.bodyMedium?.copyWith(color: context.colors.error)),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(onPressed: _submit, child: const Text('دخول')),
                  const SizedBox(height: AppSpacing.xl),
                  _DemoAccounts(
                    accounts: _demo[_role]!,
                    onPick: (id) => setState(() {
                      _id.text = id;
                      _password.text = '123456';
                      _error = null;
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.brand.header,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppRadius.header)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.xl),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(color: context.colors.surface, shape: BoxShape.circle),
                child: ClipOval(child: Image.asset('assets/images/faculty_logo_round.png', width: 104)),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Uni_Guide', style: context.text.headlineMedium?.copyWith(color: context.brand.onHeader)),
              Text(
                'دليل كلية الهندسة الكهربائية والإلكترونية',
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: context.brand.onHeader),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(width: 40, height: 3, color: context.brand.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({required this.accounts, required this.onPick});
  final List<(String, String)> accounts;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final info = context.status.of(StatusTone.info);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: info.container, borderRadius: AppRadius.cardBorder),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: info.onContainer),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'حسابات تجريبية — كلمة المرور 123456',
                style: context.text.labelLarge?.copyWith(color: info.onContainer),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (id, name) in accounts) ActionChip(label: Text('$name ($id)'), onPressed: () => onPick(id)),
            ],
          ),
        ],
      ),
    );
  }
}
