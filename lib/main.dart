import 'package:material_ui/material_ui.dart';

void main() => runApp(const SidequestApp());

class SidequestApp extends StatelessWidget {
  const SidequestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sidequest',
      home: Scaffold(
        body: Center(
          child: Text('Sidequest'),
        ),
      ),
    );
  }
}
