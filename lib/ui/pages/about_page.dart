import 'package:material_ui/material_ui.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('关于应用')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
        children: const [
          _AboutCard(
            '本项目为\nU2WEB(https://github.com/suconghou/u2web)\n的Flutter版',
          ),
          _AboutCard('开源地址:\nhttps://github.com/suconghou/u2flutter'),
          _AboutCard('本项目仅作为学习使用,切勿用作其他用途\n如果你觉得有用,请Star'),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.all(10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Text(text, style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}
