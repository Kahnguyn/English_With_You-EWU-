import 'package:material_ui/material_ui.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tiến độ')),
      body: const Center(child: Text('Tiến độ – đang xây dựng')),
    );
  }
}
