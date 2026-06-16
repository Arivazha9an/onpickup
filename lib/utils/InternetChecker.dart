
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';

import '../const/colors.dart';
class ConnectivityChecker {
  static Widget checkInternetManagerWidget(Widget child, Function onRefresh) {
    return FutureBuilder(
      future: InternetConnectionChecker().hasConnection,
      builder: (context, snapshot) {
        if (snapshot.hasData && !snapshot.hasError && snapshot.data == true) {
          return child;
        }
        if (snapshot.connectionState == ConnectionState.done) {
          return Scaffold(
            // backgroundColor: whiteColor,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    height: MediaQuery
                        .of(context)
                        .size
                        .height * 0.25,
                  ),
                  Container(
                      height: 200,
                      width: 200,
                      decoration: const BoxDecoration(
                        // color: whiteColor,
                          shape: BoxShape.circle),
                      child: Icon(
                        Icons.signal_wifi_off_outlined,
                        color: kPrimaryColor,
                        size: 80,
                      )),
                  const SizedBox(height: 20),
                  const Text("No Network !",
                      style: TextStyle(
                        // color: blackColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  const Text("Looks like something went wrong",
                      style: TextStyle(
                        // color: blackColor,
                          fontSize: 16)),
                  const SizedBox(height: 30),
                  ElevatedButton(
                      style: ButtonStyle(
                        padding: MaterialStateProperty.all(
                            const EdgeInsets.symmetric(
                                vertical: 15, horizontal: 50)),
                        foregroundColor: MaterialStateProperty.all(Colors.black),
                        backgroundColor: MaterialStateProperty.all(kPrimaryColor),
                      ),
                      child: const Text("Try Again",
                          style: TextStyle(
                              fontFamily: "Poppins",
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold)),
                      onPressed: () => onRefresh())
                ],
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}