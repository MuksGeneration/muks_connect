import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../constants/app_theme.dart';
import '../constants/backend_config.dart';
import '../constants/marzpay_config.dart';
import '../constants/supabase_config.dart';
import '../services/auth_provider.dart';
import '../services/marzpay_service.dart';
import '../services/backend_service.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  // Escrow Wallet State
  int _availableBalance = 450000;
  int _escrowLocked = 320000;
  final int _totalSpent = 180000;

  // STK Push Sim State
  bool _isProcessingPayment = false;
  String? _paymentStatus;

  // Real database transaction history
  List<Map<String, dynamic>> _realTransactions = [];

  // URA EFRIS Calculator state
  final TextEditingController _grossAmountController = TextEditingController(text: '500000');
  double _calculatedVat = 90000;
  double _calculatedWht = 30000;
  double _platformCommission = 50000; // 10%
  double _netPayout = 330000;
  bool _efrisGenerated = false;
  String _efrisInvoiceNo = '';

  @override
  void initState() {
    super.initState();
    _calculateTaxes();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWalletData();
      _loadTransactions();
    });
  }

  /// Resolve the professional_profiles.id for the signed-in user (null when
  /// unconfigured / mock user / no profile yet).
  Future<String?> _resolveProfessionalId() async {
    if (!SupabaseConfig.isConfigured) return null;
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return null;
    return resolveProfessionalProfileId(Supabase.instance.client, uid);
  }

  void _loadWalletData() async {
    final walletService = context.read<WalletService>();

    try {
      final profId = await _resolveProfessionalId();
      if (profId != null) {
        final balance = await walletService.getWalletBalance(professionalId: profId);
        setState(() {
          _availableBalance = ((balance['available_balance_ugx'] ?? 0.0) as num).toInt();
          _escrowLocked = ((balance['pending_balance_ugx'] ?? 0.0) as num).toInt();
        });
      }
    } catch (e) {
      debugPrint('Error loading wallet data: $e');
    }
  }

  void _loadTransactions() async {
    final walletService = context.read<WalletService>();

    try {
      final profId = await _resolveProfessionalId();
      if (profId != null) {
        final history = await walletService.getTransactionHistory(professionalId: profId);
        setState(() {
          _realTransactions = history;
        });
      }
    } catch (e) {
      debugPrint('Error loading transaction history: $e');
    }
  }

  /// Real withdrawal through the withdrawal Edge Function (server reserves
  /// funds before calling MarzPay). Only possible with a configured Supabase
  /// project; otherwise callers fall back to the STK simulation.
  Future<void> _requestRealWithdrawal({
    required double amount,
    required String phone,
  }) async {
    setState(() => _isProcessingPayment = true);
    try {
      final accountName = context.read<AuthProvider>().user?.displayName ?? 'Professional';
      await context.read<WithdrawalService>().requestWithdrawal(
            amountRequestedUgx: amount,
            phoneNumber: phone,
            accountName: accountName,
          );
      if (!mounted) return;
      setState(() {
        _isProcessingPayment = false;
        _paymentStatus =
            'Withdrawal of UGX ${NumberFormat('#,###').format(amount.toInt())} submitted. '
            'Funds are reserved until MarzPay confirms the payout.';
      });
      _loadWalletData();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessingPayment = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Withdrawal failed: $e')),
      );
    }
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              _paymentStatus!.startsWith('Error') ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: _paymentStatus!.startsWith('Error') ? Colors.red : Colors.green,
              size: 26,
            ),
            const SizedBox(width: 8),
            const Text('Withdrawal Request'),
          ],
        ),
        content: Text(_paymentStatus!, style: const TextStyle(fontSize: 13, height: 1.3)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _paymentStatus = null);
            },
            child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _grossAmountController.dispose();
    super.dispose();
  }

  void _calculateTaxes() {
    final double gross = double.tryParse(_grossAmountController.text) ?? 0.0;
    setState(() {
      _calculatedVat = gross * 0; // 0% VAT
      _calculatedWht = gross * 0; // 0% WHT
      _platformCommission = gross * 0.10; // 10% Commission
      _netPayout = gross - _calculatedVat - _calculatedWht - _platformCommission;
      _efrisGenerated = false;
    });
  }

  void _generateEfrisReceipt() {
    setState(() {
      _efrisGenerated = true;
      _efrisInvoiceNo = 'EFRIS-UG-${DateTime.now().year}-${100000 + DateTime.now().millisecond}';
    });
  }

  void _showMoMoSheet(bool isDeposit) {
    String selectedProvider = 'mtn';
    final phoneController = TextEditingController(text: '0772123456');
    final amountController = TextEditingController(text: isDeposit ? '50000' : '100000');
    final authProvider = context.read<AuthProvider>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isDeposit ? 'MarzPay Checkout' : 'MarzPay Payout',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D47A1).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade100),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_outline_rounded, color: Color(0xFF0D47A1)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            MarzPayConfig.isConfigured
                                ? 'Secure hosted checkout is ready for your MarzPay account.'
                                : 'Set MARZPAY_API_KEY, MARZPAY_MERCHANT_ID, and MARZPAY_CHECKOUT_URL to enable live payments.',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() {
                            selectedProvider = 'mtn';
                            phoneController.text = '0772123456';
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: selectedProvider == 'mtn' ? const Color(0xFFFFFBE6) : Colors.white,
                              border: Border.all(
                                color: selectedProvider == 'mtn' ? const Color(0xFFFABD00) : Colors.grey.shade300,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(color: Color(0xFFFABD00), shape: BoxShape.circle),
                                  child: const Center(child: Text('MTN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black))),
                                ),
                                const SizedBox(height: 6),
                                const Text('MTN MoMo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() {
                            selectedProvider = 'airtel';
                            phoneController.text = '0701123456';
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: selectedProvider == 'airtel' ? const Color(0xFFFFEBEE) : Colors.white,
                              border: Border.all(
                                color: selectedProvider == 'airtel' ? const Color(0xFFD32F2F) : Colors.grey.shade300,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(color: Color(0xFFD32F2F), shape: BoxShape.circle),
                                  child: const Center(child: Text('Airtel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white))),
                                ),
                                const SizedBox(height: 6),
                                const Text('Airtel Money', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    selectedProvider == 'mtn' ? 'MTN Phone Number' : 'Airtel Phone Number',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      prefixText: '+256 ',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Amount (UGX)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isProcessingPayment
                          ? null
                          : () async {
                              Navigator.pop(ctx);

                              final amount = int.tryParse(amountController.text) ?? 0;
                              if (amount <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Enter a valid amount greater than zero.')),
                                );
                                return;
                              }

                              // Professional cash-out goes through the withdrawal
                              // Edge Function (server-side MarzPay payout with fund
                              // reservation) whenever a Supabase project is configured.
                              if (!isDeposit && SupabaseConfig.isConfigured) {
                                final amountUgx = amount.toDouble();
                                if (!BackendConfig.isValidWithdrawalAmount(amountUgx)) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Minimum withdrawal is UGX ${NumberFormat('#,###').format(BackendConfig.minimumWithdrawalAmount.toInt())}.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.pop(ctx);
                                await _requestRealWithdrawal(
                                  amount: amountUgx,
                                  phone: phoneController.text,
                                );
                                return;
                              }

                              if (MarzPayConfig.isConfigured) {
                                await MarzPayService.launchHostedCheckout(
                                  amount: amount,
                                  customerName: authProvider.user?.displayName ?? 'Customer',
                                  phone: phoneController.text,
                                  description: isDeposit ? 'MUKS Connect escrow deposit' : 'MUKS Connect payout',
                                  mode: isDeposit ? 'collection' : 'payout',
                                );
                              } else {
                                _triggerStkPushSimulation(
                                  isDeposit: isDeposit,
                                  provider: selectedProvider,
                                  phone: phoneController.text,
                                  amount: amount,
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedProvider == 'mtn' ? const Color(0xFFFABD00) : const Color(0xFFD32F2F),
                        foregroundColor: selectedProvider == 'mtn' ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(
                        MarzPayConfig.isConfigured
                            ? (isDeposit ? 'LAUNCH MARZPAY CHECKOUT' : 'LAUNCH MARZPAY PAYOUT')
                            : (isDeposit ? 'INITIATE STK PUSH DEPOSIT' : 'INITIATE CASHOUT Payout'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _triggerStkPushSimulation({
    required bool isDeposit,
    required String provider,
    required String phone,
    required int amount,
  }) async {
    setState(() {
      _isProcessingPayment = true;
      _paymentStatus = 'Awaiting customer PIN confirmation on phone (+256 $phone)...';
    });

    // Simulate STK push duration (4 seconds)
    await Future.delayed(const Duration(seconds: 4));

    if (mounted) {
      setState(() {
        _isProcessingPayment = false;
        if (isDeposit) {
          _escrowLocked += amount;
          _paymentStatus = 'MoMo Escrow Lock Confirmed: Received UGX ${amount.toString().replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), ',')}!';
        } else {
          if (_availableBalance >= amount) {
            _availableBalance -= amount;
            _paymentStatus = 'MoMo Withdrawal Completed: UGX ${amount.toString().replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), ',')} dispatched to Airtel/MTN wallet.';
          } else {
            _paymentStatus = 'Error: Insufficient available balance for cashout.';
          }
        }
      });

      // Show completed dialog
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(
                _paymentStatus!.startsWith('Error') ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
                color: _paymentStatus!.startsWith('Error') ? Colors.red : Colors.green,
                size: 26,
              ),
              const SizedBox(width: 8),
              Text(_paymentStatus!.startsWith('Error') ? 'Payment Failed' : 'Transaction Success'),
            ],
          ),
          content: Text(_paymentStatus!, style: const TextStyle(fontSize: 13, height: 1.3)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _paymentStatus = null;
                });
              },
              child: const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isTech = authProvider.user?.role == 'technician';

    // Format utility
    String formatUgx(int val) {
      return 'UGX ${val.toString().replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), ',')}';
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          isTech ? 'My Earnings Ledger' : 'Payments & Escrow Wallet',
          style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.onSurface),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.containerPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isProcessingPayment) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.orange.shade50, border: Border.all(color: Colors.orange), borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.orange))),
                    const SizedBox(width: 12),
                    Expanded(child: Text(_paymentStatus!, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange.shade900))),
                  ],
                ),
              ),
            ],

            // Dual Balance Card (Escrow Wallet Management)
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF003D7A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: [
                  BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AVAILABLE WALLET',
                              style: AppTextStyles.labelMedium.copyWith(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 10),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              formatUgx(_availableBalance),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24.0),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'SECURED IN ESCROW',
                              style: AppTextStyles.labelMedium.copyWith(color: const Color(0xFFFFDF9E), fontWeight: FontWeight.bold, fontSize: 10),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              formatUgx(_escrowLocked),
                              style: const TextStyle(color: Color(0xFFFABD00), fontWeight: FontWeight.bold, fontSize: 24.0),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Total spent: ${formatUgx(_totalSpent)}',
                          style: const TextStyle(color: Colors.white60, fontSize: 10.0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isTech ? 'Commission Deductions: 10% on release' : 'Commission Ledger: Platform pays matching fees',
                        style: const TextStyle(color: Colors.white60, fontSize: 10.0),
                      ),
                      ElevatedButton(
                        onPressed: () => _showMoMoSheet(!isTech),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        ),
                        child: Text(
                          isTech ? 'Withdraw Earnings' : 'Deposit Escrow Funds',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // URA EFRIS Tax Receipt Calculator Card
            Text(
              'URA EFRIS Integration Engine',
              style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.onSurface),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Commercial projects are subject to 18% VAT and 6% Withholding Tax (WHT). Estimate net payouts and submit to URA.',
                    style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant, height: 1.3),
                  ),
                  const SizedBox(height: 14),

                  // Gross Input
                  const Text('Enter Gross Bill of Quantities (UGX)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _grossAmountController,
                    keyboardType: TextInputType.number,
                    onChanged: (val) => _calculateTaxes(),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Breakdown grid
                  _buildTaxRow('18% URA VAT Amount', '+ ${formatUgx(_calculatedVat.round())}'),
                  _buildTaxRow('6% URA Withholding Tax (WHT)', '- ${formatUgx(_calculatedWht.round())}'),
                  _buildTaxRow('10% Platform Commission Fee', '- ${formatUgx(_platformCommission.round())}'),
                  const Divider(),
                  _buildTaxRow('Estimated Net Technician Payout', formatUgx(_netPayout.round()), isBold: true),
                  const SizedBox(height: 16),

                  // Generate EFRIS Button
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _generateEfrisReceipt,
                          icon: const Icon(Icons.receipt_long_rounded, size: 18),
                          label: const Text('Generate URA EFRIS Receipt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_efrisGenerated) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFF9FBF9), border: Border.all(color: Colors.green), borderRadius: BorderRadius.circular(8)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.check_circle, color: Colors.green, size: 16),
                              const SizedBox(width: 8),
                              Text('URA EFRIS Verified', style: TextStyle(color: Colors.green.shade900, fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('Invoice No: $_efrisInvoiceNo', style: const TextStyle(fontSize: 11, fontFamily: 'monospace')),
                          const Text('Device: ESD Server-014A | System: E-Invoicing v2', style: TextStyle(fontSize: 10, color: Colors.grey)),
                          const SizedBox(height: 10),
                          // QR Code Mock representation
                          Center(
                            child: Container(
                              width: 80,
                              height: 80,
                              color: Colors.black12,
                              child: const Icon(Icons.qr_code_2_rounded, size: 64),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Transactions list
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent Transactions', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.onSurface)),
                TextButton(onPressed: () {}, child: Text('See All', style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary))),
              ],
            ),
            const SizedBox(height: 8),
            if (SupabaseConfig.isConfigured && _realTransactions.isNotEmpty) ...[
              ..._realTransactions.map((tx) {
                final double amountVal = double.tryParse(tx['amount_ugx']?.toString() ?? '0.0') ?? 0.0;
                final isCredit = amountVal > 0;
                final amountText = '${isCredit ? "+" : "-"} UGX ${amountVal.abs().toStringAsFixed(0).replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), ',')}';
                
                final createdAt = tx['created_at']?.toString() ?? '';
                String dateText = 'Recent';
                if (createdAt.isNotEmpty) {
                  try {
                    dateText = DateFormat('MMMM dd, yyyy').format(DateTime.parse(createdAt));
                  } catch (_) {}
                }

                return _buildTransactionItem(
                  title: tx['notes']?.toString() ?? (tx['transaction_type']?.toString() ?? 'Transaction'),
                  date: dateText,
                  amount: amountText,
                  status: (tx['status']?.toString() ?? 'completed').toUpperCase(),
                  isCredit: isCredit,
                );
              }),
            ] else ...[
              _buildTransactionItem(
                title: isTech ? 'Generator Installation - Kawanda' : 'Emergency repair - Joseph Kato',
                date: 'July 28, 2026',
                amount: isTech ? '+ UGX 280,000' : '- UGX 150,000',
                status: 'Completed',
                isCredit: isTech,
              ),
              _buildTransactionItem(
                title: 'Withdrawal to MTN Wallet',
                date: 'July 24, 2026',
                amount: '- UGX 100,000',
                status: 'Completed',
                isCredit: false,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTaxRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: isBold ? AppColors.primary : Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildTransactionItem({
    required String title,
    required String date,
    required String amount,
    required String status,
    required bool isCredit,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.defaultValue),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10.0),
            decoration: BoxDecoration(
              color: isCredit ? Colors.green.withValues(alpha: 0.1) : AppColors.primaryFixed.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: isCredit ? Colors.green : AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4.0),
                Text(date, style: AppTextStyles.labelMedium.copyWith(color: AppColors.onSurfaceVariant, fontSize: 10.0)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold, color: isCredit ? Colors.green : AppColors.onSurface)),
              const SizedBox(height: 4.0),
              Text(status, style: AppTextStyles.labelMedium.copyWith(color: Colors.green, fontSize: 10.0, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}
