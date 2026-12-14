import 'package:material_ui/material_ui.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản')),
      body: const Center(child: Text('Tài khoản – đang xây dựng')),
    );
  }
}
