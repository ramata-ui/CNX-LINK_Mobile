import 'package:flutter/material.dart';

// Racine de l'application CNX Link.
// Le thème CNX et la navigation viendront ici aux étapes suivantes.
class ApplicationCnx extends StatelessWidget {
  const ApplicationCnx({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'CNX Link',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(child: Text('CNX Link')),
      ),
    );
  }
}
