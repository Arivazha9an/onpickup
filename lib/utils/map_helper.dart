import 'package:flutter/material.dart';
// import 'package:widget_to_marker/widget_to_marker.dart';

class TextOnImage extends StatelessWidget {
  const TextOnImage({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        //  Image(
        //   image: const AssetImage("assets/images/driver.png"),
        //   height: 80,
        //   width: 80,
        // ),
        Icon(Icons.local_taxi, size: 80, color: Colors.red),
        Text(text, style: TextStyle(color: Colors.black)),
      ],
    );
  }
}
