import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/kyc_controller/BankDetailsController.dart';
import 'package:onpick/utils/InternetChecker.dart';

class BankDetailsScreen extends StatelessWidget {
  BankDetailsScreen({super.key});

  final BankDetailsController c = Get.put(BankDetailsController());

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return ConnectivityChecker.checkInternetManagerWidget(
       Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),

        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          title: const Text(
            " Add Bank Details",
            style: TextStyle(
              color: Colors.black,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              Get.back();
            },
          ),
        ),

        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Form(
            key: c.formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              children: [
                SizedBox(height: h * 0.01),

                SizedBox(height: h * 0.01),

                Center(
                  child: Container(
                    width: w * 0.90,
                    padding: const EdgeInsets.symmetric(vertical: 25),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label("Account Holder Name"),
                        _field(
                          controller: c.name,
                          hint: "Enter full name",
                          validator: (v) => v == null || v.trim().isEmpty
                              ? "Name is required"
                              : null,
                        ),

                        SizedBox(height: h * 0.02),

                        _label("Account Number"),
                        _field(
                          controller: c.account,
                          hint: "Enter account number",
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: (v) => v == null || v.length < 8
                              ? "Minimum 8 digits required"
                              : null,
                        ),

                        SizedBox(height: h * 0.02),
                        _label("Bank Name"),
                        _field(
                          controller: c.bankName,
                          hint: "e.g. National Commercial Bank",
                          validator: (v) => v == null || v.trim().isEmpty
                              ? "Bank Name is required"
                              : null,
                        ),
                        SizedBox(height: h * 0.02),
                        _label("Branch Name"),
                        _field(
                          controller: c.branchName,
                          hint: "e.g. Half Way Tree",
                          validator: (v) => v == null || v.trim().isEmpty
                              ? "branch Name is required"
                              : null,
                        ),

                        SizedBox(height: h * 0.02),

                        _label("SWIFT / BIC Code"),
                        _field(
                          controller: c.swiftCode,
                          hint: "e.g. JNCBJMKN",
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[A-Za-z0-9]'),
                            ),
                            LengthLimitingTextInputFormatter(11),
                          ],
                          onChanged: c.onSwiftChanged,
                          validator: (v) {
                            if (v == null || v.isEmpty)
                              return "SWIFT/BIC is required";
                            if (v.length < 8 || v.length > 11) {
                              return "SWIFT/BIC must be 8–11 characters";
                            }
                            return null;
                          },
                        ),

                        SizedBox(height: h * 0.02),

                        _label("Account Type"),
                        _field(
                          controller: c.accountType,
                          hint: "e.g. Savings",
                          validator: (v) => v == null || v.trim().isEmpty
                              ? "Account Type is required"
                              : null,
                        ),

                        SizedBox(height: h * 0.02),

                        _label("Payment Method"),
                        _field(
                          controller: c.paymentMethod,
                          hint: "e.g. Bank Transfer",
                          validator: (v) => v == null || v.trim().isEmpty
                              ? "Payment Method is required"
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: h * 0.15), // Empty space only
              ],
            ),
          ),
        ),

        // ---------------- BOTTOM FIXED SECTION ---------------- //
        bottomNavigationBar: Obx(() {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 15),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Your details are safe and encrypted.",
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    height: 55,
                    width: w,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        if (c.formKey.currentState!.validate()) {
                          c.saveBankDetails();
                        }
                      },

                      child: const Text(
                        "Add Bank Details",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ), () {
      Navigator.pushReplacement(context,
          MaterialPageRoute(
              builder: (BuildContext context) => BankDetailsScreen()));
    }
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 18, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    Function(String)? onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        onChanged: onChanged,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: const Color(0xFFF0F2F5),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 18,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          errorStyle: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }
}
