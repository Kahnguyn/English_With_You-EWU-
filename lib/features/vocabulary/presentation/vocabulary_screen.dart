import 'package:material_ui/material_ui.dart';

class VocabularyScreen extends StatelessWidget {
  const VocabularyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Từ vựng')),
      body: const Center(child: Text('Từ vựng – đang xây dựng')),
    );
  }
}
