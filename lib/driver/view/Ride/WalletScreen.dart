import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/wallet_controller.dart';

class WalletScreen extends StatefulWidget {
  WalletScreen({super.key});

  static const _bg = Color(0xFF111315);
  static const _card = Color(0xFF1C1F24);
  static const _border = Color(0xFF2A2E35);
  static const _blue = kPrimaryColor;
  static const _textPrimary = Color(0xFFE4E6EB);
  static const _textSecondary = Color(0xFF8A8F98);

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final WalletController controller = Get.put(WalletController());

  @override
  void initState() {
    super.initState();
    controller.fetchWallet();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return GetBuilder<WalletController>(
      initState: (_) async {
        await controller.fetchWallet();
      },
      builder: (controller) {
        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: bg,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            centerTitle: true,
            leading: IconButton(
              icon:  Icon(
                Icons.arrow_back_ios_new_rounded,
                color: t1,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title:  Text(
              "Wallet",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: t1,
                letterSpacing: 0.3,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: GestureDetector(
                  onTap: () => _showHelpDialog(context),
                  child:  Icon(
                    Icons.help_outline_rounded,
                    color: t1,
                    size: 22,
                  ),
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: divider),
            ),
          ),

          body: SafeArea(
            child: RefreshIndicator(
                onRefresh: () async {
                  await controller.fetchWallet();
                },
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: w * 0.05),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: h * 0.02),
              
                    // ── Balance Card ──────────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(w * 0.055),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: WalletScreen._border, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: WalletScreen._blue.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  "Available Balance",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: WalletScreen._blue,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Obx(() {
                            final balance = controller.wallet.value?.balance ?? 0.0;
              
                            return Text(
                              "\$${balance.toStringAsFixed(2)}",
                              style:  TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                color: t1,
                                letterSpacing: -1,
                              ),
                            );
                          }),
                          const SizedBox(height: 4),
                           Text(
                            "Updated just now",
                            style: TextStyle(
                              fontSize: 13,
                              color: t1,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          SizedBox(height: h * 0.025),
              
                          // Withdraw button
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: WalletScreen._blue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => _WithdrawDialog(
                                    balance: controller.wallet.value?.balance ?? 0.0,
                                    onWithdraw: (amount) {
                                      controller.withdraw(amount);
                                    },
                                  ),
                                );
                              },
                              child: const Text(
                                "Withdraw Funds",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
              
                    SizedBox(height: h * 0.03),
              
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Text(
                          "Transactions",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: t1,
                          ),
                        ),
                        Text(
                          "See all",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: WalletScreen._blue,
                          ),
                        ),
                      ],
                    ),
              
                    SizedBox(height: h * 0.018),
              
                    // ── Transaction List ──────────────────────────────
                    Obx(() {
                      if (controller.isLoading.value) {
                        return const Center(child: CircularProgressIndicator());
                      }
              
                      if (controller.transactions.isEmpty) {
                        return const Center(
                          child: Text(
                            "No transactions yet",
                            style: TextStyle(color: Colors.white70),
                          ),
                        );
                      }
              
                      return Column(
                        children: controller.transactions.map((tx) {
                          final isCredit = tx.type == "credit";
              
                          return _buildTx(
                            context: context,
                            icon: isCredit
                                ? Icons.directions_car_rounded
                                : Icons.north_east_rounded,
                            title: isCredit ? "Ride Earnings" : "Withdrawal",
                            date: _formatDate(tx.createdAt),
                            amount:
                                "${isCredit ? '+' : '-'}\$${tx.amount.toStringAsFixed(2)}",
                            isCredit: isCredit,
                          );
                        }).toList(),
                      );
                    }),
              
                    SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}  •  "
        "${date.hour}:${date.minute.toString().padLeft(2, '0')}";
  }

  Widget _buildTx({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String date,
    required String amount,
    required bool isCredit,
  }) {
    final theme = Theme.of(context);

    final card = theme.cardColor;
    final border = theme.dividerColor;
    final t1 = theme.colorScheme.onSurface;
    final t2 = theme.colorScheme.onSurface.withOpacity(0.6);

    final accent = const  Color(0xFFFFA500);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: card, // ✅ dynamic
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        children: [
          /// ICON BOX
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isCredit
                  ? accent.withOpacity(0.12)
                  : t2.withOpacity(0.08), // ✅ dynamic
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isCredit ? accent : t2, // ✅ dynamic
              size: 20,
            ),
          ),

          const SizedBox(width: 14),

          /// TEXT
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: t1, // ✅ dynamic
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  date,
                  style: TextStyle(
                    fontSize: 12,
                    color: t2, // ✅ dynamic
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),

          /// AMOUNT
          Text(
            amount,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isCredit ? accent : t1, // ✅ dynamic
            ),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: WalletScreen._border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               Text(
                "Wallet Help",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: t1,
                ),
              ),
              const SizedBox(height: 14),
               Text(
                "• Earnings from completed trips go to your wallet.\n"
                "• Tap Withdraw to transfer to your bank.\n"
                "• History shows all payouts and withdrawals.\n"
                "• Contact support for any discrepancies.",
                style: TextStyle(
                  fontSize: 14,
                  height: 1.7,
                  color: t1,
                ),
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WalletScreen._blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "Got it",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WithdrawDialog extends StatefulWidget {
  final double balance;
  final Function(double) onWithdraw;

  const _WithdrawDialog({
    required this.balance,
    required this.onWithdraw,
  });

  @override
  State<_WithdrawDialog> createState() => _WithdrawDialogState();
}

class _WithdrawDialogState extends State<_WithdrawDialog> {
  final TextEditingController _amountController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _handleWithdraw() async {
    final amountStr = _amountController.text.trim();
    if (amountStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter an amount")),
      );
      return;
    }

    final amount = double.tryParse(amountStr);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid amount")),
      );
      return;
    }

    if (amount > widget.balance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Insufficient balance")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await widget.onWithdraw(amount);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: w * 0.05),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(w * 0.05),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1F24),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF33383F), width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Withdraw Funds",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFF9CA3AF),
                    size: 22,
                  ),
                ),
              ],
            ),
            SizedBox(height: h * 0.025),

            // ── Balance Info ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF111315),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF33383F)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Available Balance",
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                  Text(
                    "\$${widget.balance.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: h * 0.025),

            // ── Amount Input ──────────────────────────────────────────
            const Text(
              "Amount to Withdraw",
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              decoration: InputDecoration(
                hintText: "0.00",
                hintStyle: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4B5563),
                ),
                prefixText: "\$ ",
                prefixStyle: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFF33383F),
                    width: 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFF33383F),
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFF33383F),
                    width: 1,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),
            SizedBox(height: h * 0.015),
            Text(
              "Minimum withdrawal: \$20.00",
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF9CA3AF),
              ),
            ),
            SizedBox(height: h * 0.03),

            // ── Withdraw Button ─────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isLoading ? null : _handleWithdraw,
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        "Withdraw Funds",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Small stat chip ───────────────────────────────────────────────
class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1F24),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2A2E35), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF8A8F98),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF3B82F6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
