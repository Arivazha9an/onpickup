// import 'package:flutter/material.dart';
//
// class VerifyIdentityScreen extends StatelessWidget {
//   const VerifyIdentityScreen({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     final height = MediaQuery.of(context).size.height;
//     final width = MediaQuery.of(context).size.width;
//
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         leading: GestureDetector(
//           onTap: () => Navigator.pop(context),
//           child: const Icon(Icons.arrow_back, color: Colors.black),
//         ),
//       ),
//
//       body: Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 22),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             const SizedBox(height: 10),
//
//             /// 🔥 Title
//             const Text(
//               "Verify Your Identity",
//               style: TextStyle(
//                 fontSize: 28,
//                 fontWeight: FontWeight.w700,
//                 color: Colors.black,
//               ),
//             ),
//
//             const SizedBox(height: 30),
//
//             /// 🔥 Center Shield Illustration
//             Center(
//               child: Image.asset(
//                 "assets/verify_shield.png", // replace with your image
//                 height: height * 0.32,
//                 width: height * 0.32,
//                 fit: BoxFit.contain,
//               ),
//             ),
//
//             const SizedBox(height: 30),
//
//             /// 🔥 Description Text
//             const Text(
//               "To ensure the safety and security of the "
//               "OnPickup platform for everyone, we need to "
//               "verify your identity. Please have an official ID "
//               "ready for the next step.",
//               textAlign: TextAlign.center,
//               style: TextStyle(
//                 fontSize: 16,
//                 height: 1.5,
//                 color: Colors.black54,
//               ),
//             ),
//
//             const Spacer(),
//
//             SafeArea(
//               child: SizedBox(
//                 width: width,
//                 height: 55,
//                 child: ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: const Color(0xFF007BFF),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                   onPressed: () {},
//                   child: const Text(
//                     "Continue",
//                     style: TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//
//             const SizedBox(height: 25),
//           ],
//         ),
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/utils/InternetChecker.dart';

class VerifyIdentityScreen extends StatelessWidget {
  const VerifyIdentityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return ConnectivityChecker.checkInternetManagerWidget(
       Scaffold(
        backgroundColor: Color(0xFFF4F6F7),
        appBar: AppBar(
          // backgroundColor: Colors.white,
          backgroundColor: Color(0xFFF4F6F7),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              Get.back();
            },
          ),
        ),

        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),

              const Text(
                "Verify Your Identity",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: 30),

              Center(
                child: Image.asset(
                  "assets/images/verify_shield.png",
                  height: height * 0.32,
                  width: height * 0.32,
                  fit: BoxFit.contain,
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                "To ensure the safety and security of the "
                "OnPickup platform for everyone, we need to "
                "verify your identity. Please have an official ID "
                "ready for the next step.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: Colors.black54,
                ),
              ),

              const Spacer(),

              SafeArea(
                child: SizedBox(
                  width: width,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007BFF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {},
                    child: const Text(
                      "Continue",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ), () {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (BuildContext context) => VerifyIdentityScreen()));
    });

  }
}

//
// import 'package:flutter/material.dart';
//
// class VerifyIdentityScreen extends StatelessWidget {
//   const VerifyIdentityScreen({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     final height = MediaQuery.of(context).size.height;
//     final width = MediaQuery.of(context).size.width;
//
//     return Scaffold(
//       backgroundColor: Colors.white,
//
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         leading: GestureDetector(
//           onTap: () => Navigator.pop(context),
//           child: const Icon(Icons.arrow_back, color: Colors.black),
//         ),
//       ),
//
//       body: Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 22),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             const SizedBox(height: 10),
//
//             const Text(
//               "Verify Your Identity",
//               style: TextStyle(
//                 fontSize: 28,
//                 fontWeight: FontWeight.w700,
//                 color: Colors.black,
//               ),
//             ),
//
//             const SizedBox(height: 30),
//
//             Center(
//               child: Container(
//                 height: height * 0.25,
//                 width: height * 0.28,
//                 decoration: const BoxDecoration(
//                   shape: BoxShape.circle,
//                   gradient: LinearGradient(
//                     colors: [Color(0xFF0D626D), Color(0xFF053B40)],
//                     begin: Alignment.topLeft,
//                     end: Alignment.bottomRight,
//                   ),
//                 ),
//                 child: Center(
//                   child: Icon(
//                     Icons.verified_user_outlined,
//                     size: height * 0.12,
//                     color: Colors.white,
//                   ),
//                 ),
//               ),
//             ),
//
//             const SizedBox(height: 40),
//
//             const Text(
//               "To ensure the safety and security of the "
//               "OnPickup platform for everyone, we need to "
//               "verify your identity. Please have an official ID "
//               "ready for the next step.",
//               textAlign: TextAlign.center,
//               style: TextStyle(
//                 fontSize: 16,
//                 height: 1.5,
//                 color: Colors.black54,
//               ),
//             ),
//
//             const Spacer(),
//
//             SafeArea(
//               child: SizedBox(
//                 width: width,
//                 height: 55,
//                 child: ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: const Color(0xFF007BFF),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                   ),
//                   onPressed: () {},
//                   child: const Text(
//                     "Continue",
//                     style: TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//
//             const SizedBox(height: 25),
//           ],
//         ),
//       ),
//     );
//   }
// }
