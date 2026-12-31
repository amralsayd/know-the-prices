import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/countries.dart';
import '../../shared/app.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

const ageGroups = ['18 - 24', '25 - 34', '35 - 44', '45 - 54', '55 فأكثر'];

/// القيمة المحفوظة عربية، والمعروض بلغة الواجهة.
String _ageLabel(String group) =>
    group == ageGroups.last ? tr(group, '55 or older') : group;

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('بياناتي', 'My details'))),
        body: FutureBuilder(
          future: db.watchProfile().first,
          builder: (_, snapshot) =>
              snapshot.data == null ? const SizedBox() : _ProfileForm(snapshot.data!),
        ),
      );
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm(this.profile);
  final Profile profile;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _email = TextEditingController(text: widget.profile.email);

  /// فئة حُذفت من القائمة، أو جاءت من نسخة احتياطية قديمة، تُعرض «غير محدد».
  late String? _age =
      ageGroups.contains(widget.profile.ageGroup) ? widget.profile.ageGroup : null;
  late String _country = widget.profile.country;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    await db.saveProfile(
        country: _country, name: _text(_name), ageGroup: _age, email: _text(_email));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(tr('بياناتك محفوظة على الجوال فقط.', 'Your details are stored on this phone only.')),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: tr('الاسم', 'Name')),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(isExpanded: true, 
              initialValue: _age,
              decoration: InputDecoration(labelText: tr('الفئة العمرية', 'Age group')),
              items: [
                DropdownMenuItem(value: null, child: Text(tr('غير محدد', 'Not set'))),
                for (final a in ageGroups) DropdownMenuItem(value: a, child: Text(_ageLabel(a))),
              ],
              onChanged: (v) => _age = v,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: tr('البريد الإلكتروني', 'Email')),
              validator: (v) => v!.trim().isEmpty || RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim())
                  ? null
                  : tr('اكتب بريدًا صحيحًا', 'Enter a valid email'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: _country,
              decoration: InputDecoration(labelText: tr('الدولة والعملة', 'Country and currency')),
              items: [
                for (final c in countries)
                  DropdownMenuItem(value: c.code, child: Text('${c.name} (${c.currencyName})')),
              ],
              onChanged: (v) => _country = v!,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: Text(tr('حفظ', 'Save'))),
          ],
        ),
      );
}
