import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/custom_button.dart';
import 'login_screen.dart';
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _phone = TextEditingController();
  final _business = TextEditingController();
  final _address = TextEditingController();
  String _role = 'student';
  bool _busy = false;
  String? _error;

  bool get _isMerchant => _role == 'merchant';

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm, _phone, _business, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context.read<AuthProvider>().register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          phone: _phone.text,
          role: _role,
          businessName: _isMerchant ? _business.text : null,
          address: _isMerchant ? _address.text : null,
        );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    if (_isMerchant) {
      // Le commerçant n'est pas connecté : il attend l'approbation de l'admin.
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Demande envoyée'),
          content: const Text(
              'Votre compte commerçant a été créé. Il doit être approuvé par l\'administrateur avant de pouvoir vous connecter.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      Navigator.of(context).popUntil((r) => r.isFirst); // AuthGate affiche l'accueil étudiant
    }
  }

  Widget _gap() => const SizedBox(height: 16);

  Widget _roleChip(String value, String label, IconData icon) {
    final selected = _role == value;
    return Expanded(
      child: ChoiceChip(
        label: SizedBox(
          width: double.infinity,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: selected ? Colors.white : AppColors.muted),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: selected ? Colors.white : AppColors.muted, fontWeight: FontWeight.w700)),
          ]),
        ),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.primary,
        onSelected: _busy ? null : (_) => setState(() => _role = value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthBackground(
        child: AppCard(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Align(alignment: Alignment.centerLeft, child: BrandLogo()),
              const SizedBox(height: 8),
              Text(_isMerchant ? 'Créer un compte commerçant' : 'Créer un compte étudiant',
                  style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 16),
              Row(children: [
                _roleChip('student', 'Étudiant', Icons.school_outlined),
                const SizedBox(width: 10),
                _roleChip('merchant', 'Commerçant', Icons.storefront_outlined),
              ]),
              const SizedBox(height: 20),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: _isMerchant ? 'Nom du responsable' : 'Nom complet'),
                validator: Validators.name,
              ),
              if (_isMerchant) ...[
                _gap(),
                TextFormField(
                  controller: _business,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nom du commerce'),
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Nom du commerce requis' : null,
                ),
                _gap(),
                TextFormField(
                  controller: _address,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Adresse du commerce'),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Adresse requise' : null,
                ),
              ],
              _gap(),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: Validators.email,
              ),
              _gap(),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Mot de passe (8 caractères min.)'),
                validator: Validators.newPassword,
              ),
              _gap(),
              TextFormField(
                controller: _confirm,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirmer le mot de passe'),
                validator: (v) => v != _password.text ? 'Les mots de passe diffèrent' : null,
              ),
              _gap(),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Téléphone'),
                validator: Validators.phone,
              ),
              const SizedBox(height: 16),
              if (_isMerchant)
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: Text(
                    'Votre compte commerçant sera activé après validation par l\'administrateur.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(12)),
                    child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ),
              PrimaryButton(
                label: _busy ? 'Création...' : (_isMerchant ? 'Envoyer ma demande' : 'S’inscrire'),
                icon: Icons.person_add_alt_1,
                loading: _busy,
                onPressed: _submit,
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('Déjà un compte ? ', style: TextStyle(color: AppColors.muted)),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Text('Se connecter', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}