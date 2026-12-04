import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../constants/app_colors.dart';
import '../models/pending_payment.dart';
import '../models/transaction_item.dart';
import '../services/auth_service.dart';
import '../services/pending_payment_service.dart';
import '../services/transaction_services.dart';
import '../services/wallet_service.dart';
import '../utils/formatters.dart';

const Color _green = Color(0xFF3DB27A);
const Color _red = Color(0xFFFF6B5E);
const Color _tileBg = Color(0xFFF1F6F6);

const int _billDetails = 3;
const int _billConfirmation = 4;
const int _billReceipt = 5;

class WalletScreen extends StatefulWidget {
  final bool hasUnreadNotifications;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onBack;

  const WalletScreen({
    super.key,
    this.hasUnreadNotifications = false,
    this.onNotificationTap,
    this.onBack,
  });

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late final _user = AuthService().currentUser!;
  late final Stream<List<TransactionItem>> _stream =
      TransactionService(_user.uid).watchTransactions();
  late final _pendingService = PendingPaymentService(_user.uid);
  late final Stream<List<PendingPayment>> _pendingStream =
      _pendingService.watchPending();
  late final _wallet = WalletService(_user.uid);
  
  final Set<String> _payingIds = {};
  int _tabIndex = 0;
  int _sheetMode = 0;
  int _chargeTab = 0;
  PendingPayment? _selectedBill;
  TransactionItem? _receipt;

  String get _title {
    switch (_sheetMode) {
      case 1:
        return _chargeTab == 0 ? 'Түрийвч цэнэглэх' : 'Түрийвчтэй холбох';
      case 2:
        return 'Төлбөр нэмэх';
      case _billDetails:
        return 'Bill Details';
      case _billConfirmation:
      case _billReceipt:
        return 'Bill Payment';
      default:
        return 'Түрийвч';
    }
  }

  // Баталгаажуулалтаас буцахад сонголтоо хадгална. Баримтаас жагсаалт руу буцна.
  VoidCallback? get _backAction {
    if (_payingIds.isNotEmpty) return null;
    if (_sheetMode == _billConfirmation) {
      return () => setState(() => _sheetMode = _billDetails);
    }
    if (_sheetMode == _billDetails || _sheetMode == _billReceipt) {
      return () => setState(() {
        _selectedBill = null;
        _receipt = null;
        _sheetMode = 0;
      });
    }
    if (_sheetMode != 0) {
      return () => setState(() {
            if (_sheetMode == 1 && _chargeTab == 1) {
              _chargeTab = 0;
            } else {
              _sheetMode = 0;
            }
          });
    }
    return widget.onBack ??
        (Navigator.canPop(context) ? () => Navigator.pop(context) : null);
  }

  Future<void> _pay(PendingPayment bill, int feeCents, String method) async {
    if (_sheetMode != _billConfirmation || _payingIds.contains(bill.id)) return;
    setState(() => _payingIds.add(bill.id));

    try {
      final db = FirebaseFirestore.instance;
      final userDoc = db.collection('users').doc(_user.uid);
      final pendingDoc = userDoc.collection('pending_payments').doc(bill.id);
      final expenseDoc = userDoc.collection('transactions').doc();
      final priceCents = (bill.amount * 100).round();
      final transactions=await _stream.first;
      if (_wallet.getBalance(transactions)<bill.amount) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Үлдэгдэл хүрэлцэхгүй байна.')),
        );
        return; 
      }
      final receipt = await db.runTransaction<TransactionItem?>((tx) async {
        final pending = await tx.get(pendingDoc);
        final data = pending.data();
        if (data == null) return null;

        if (data['amount'] != bill.amount || data['title'] != bill.title) {
          throw StateError('Төлбөр өөрчлөгдсөн байна. Жагсаалтаас дахин нээнэ үү.');
        }
        final expense = TransactionItem(
          id: expenseDoc.id,
          title: bill.title,
          date: DateTime.now(),
          amount: (priceCents + feeCents) / 100,
          isIncome: false,
        );
        tx.set(expenseDoc, {
          ...expense.toMap(),
          'billId': bill.id,
          'price': priceCents / 100,
          'fee': feeCents / 100,
          'paymentMethod': method,
        });
        tx.delete(pendingDoc);
        return expense;
      });

      if (!mounted) return;
      if (receipt == null) {
        setState(() {
          _selectedBill = null;
          _sheetMode = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Энэ төлбөр хүлээгдэж буй жагсаалтад алга байна.')),
        );
        return;
      }
      setState(() {
        _receipt = receipt;
        _sheetMode = _billReceipt;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Төлөхөд алдаа гарлаа: $e')),
      );
    } finally {
      if (mounted) setState(() => _payingIds.remove(bill.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final billOpen = _selectedBill != null;
    // MainPage нь IndexedStack ашигладаг. Android-ын буцах товчийг зөвхөн
    // түрийвч харагдаж, төлбөрийн алхам нээлттэй үед энд хүлээн авна.
    final handlePhoneBack = billOpen && Visibility.of(context);

    final screen = Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Дээд SVG дэвсгэр
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topPadding + 220,
            child: SvgPicture.asset(
              'assets/image/header.svg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 30),
                _WalletTopBar(
                  title: _title,
                  hasUnreadNotifications: widget.hasUnreadNotifications,
                  onNotificationTap: widget.onNotificationTap,
                  onBack: _backAction,
                  trailing: billOpen
                      ? PopupMenuButton<int>(
                          tooltip: 'Төлбөрийн цэс',
                          enabled: _payingIds.isEmpty,
                          icon: const Icon(Icons.more_horiz, color: Colors.white),
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 0, child: Text('Төлбөрийн жагсаалт')),
                          ],
                          onSelected: (_) => setState(() {
                            _selectedBill = null;
                            _receipt = null;
                            _sheetMode = 0;
                          }),
                        )
                      : null,
                ),
                const SizedBox(height: 40),
                Expanded(child: _buildSheet()),
              ],
            ),
          ),
        ],
      ),
    );
    return PopScope<Object?>(
      canPop: !handlePhoneBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && handlePhoneBack) _backAction?.call();
      },
      child: screen,
    );
  }

  Widget _buildSheet() {
    switch (_sheetMode) {
      case 1:
        return _ChargeView(
          wallet: _wallet,
          tab: _chargeTab,
          onTabChanged: (i) => setState(() => _chargeTab = i),
          onDone: () => setState(() {
            _sheetMode = 0;
            _chargeTab = 0;
          }),
        );
      case 2:
        return _PayView(
          wallet: _wallet,
          onDone: () => setState(() {
            _sheetMode = 0;
            _tabIndex = 1; 
          }),
        );
      case _billDetails:
      case _billConfirmation:
      case _billReceipt:
        final bill = _selectedBill!;
        return _BillDetails(
          key: ValueKey(bill.id),
          payment: bill,
          fee: 0.08, 
          stage: _sheetMode,
          receipt: _receipt,
          busy: _payingIds.contains(bill.id),
          onDone: () => setState(() => _sheetMode = _billConfirmation),
          onConfirm: (feeCents, method) => _pay(bill, feeCents, method),
        );
      case 0:
      default:
        return _walletFirstTab();
    }
  }

  Widget _walletFirstTab() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: StreamBuilder<List<TransactionItem>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Алдаа гарлаа: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = snapshot.data!;
          final balance = items.fold<double>(
            0,
            (sum, e) => sum + (e.isIncome ? e.amount : -e.amount),
          );

          // Бүхэл дүнгийн өмнөх бичлэгийг хадгалж, бутархай үлдэгдлийг центээр үзүүлнэ.
          final balanceText = balance == balance.truncateToDouble()
              ? formatMoney(balance)
              : balance.toStringAsFixed(2);
          return Column(
            children: [
              const SizedBox(height: 28),
              const Text(
                'Нийт үлдэгдэл',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                '\$$balanceText',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2B2B2B),
                ),
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ActionButton(
                    icon: Icons.add,
                    label: 'Нэмэх',
                    onTap: () => setState(() {
                      _sheetMode = 1;
                      _chargeTab = 0;
                    }),
                  ),
                  _ActionButton(
                    icon: Icons.qr_code_scanner,
                    label: 'Төлбөр',
                    onTap: () => setState(() => _sheetMode = 2),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _SegmentedTabs(
                  labels: const ['Гүйлгээнүүд', 'Хүлээгдэж буй гүйлгээ'],
                  selectedIndex: _tabIndex,
                  onChanged: (i) => setState(() => _tabIndex = i),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _tabIndex == 0
                    ? _buildTransactionList(items)
                    : _buildPendingList(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTransactionList(List<TransactionItem> items) {
    if (items.isEmpty) {
      return const Center(child: Text('Гүйлгээ байхгүй байна'));
    }
    return ListView.builder(
      key: const ValueKey('transactions'),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: items.length,
      itemBuilder: (context, i) => _TransactionRow(item: items[i]),
    );
  }

  Widget _buildPendingList() {
    return StreamBuilder<List<PendingPayment>>(
      stream: _pendingStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Алдаа гарлаа: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final pending = snapshot.data!;
        if (pending.isEmpty) {
          return const Center(child: Text('Хүлээгдэж буй гүйлгээ байхгүй'));
        }

        return ListView.builder(
          key: const ValueKey('pending'),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          itemCount: pending.length,
          itemBuilder: (context, i) {
            final p = pending[i];
            return _PendingRow(
              payment: p,
              onPay: () {
                if (!(p.amount * 100).isFinite || p.amount < 0.005) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Төлбөрийн дүн буруу байна.')),
                  );
                  return;
                }
                setState(() {
                  _selectedBill = p;
                  _receipt = null;
                  _sheetMode = _billDetails;
                });
              },
            );
          },
        );
      },
    );
  }
}

class _BillDetails extends StatefulWidget {
  final PendingPayment payment;
  final int stage;
  final TransactionItem? receipt;
  final bool busy;
  final double fee;
  final VoidCallback onDone;
  final Future<void> Function(int feeCents, String method) onConfirm;

  const _BillDetails({
    super.key,
    required this.payment,
    required this.stage,
    required this.receipt,
    required this.busy,
    required this.onDone,
    required this.onConfirm,
    required this.fee,
  }) : assert(fee >= 0 && fee <= 1);

  @override
  State<_BillDetails> createState() => _BillDetailState();
}

class _BillDetailState extends State<_BillDetails> {
  static const _methods = ['Дебит карт', 'Түрийвч'];
  int _selectedIndex = 0;
  bool _showDetails = true;

  // priceCents нь центээр илэрхийлсэн үнэ. Жишээ нь 1199 × 0.08 → 96 цент.
  int huraamj(int priceCents) => (priceCents * widget.fee).round();

  @override
  Widget build(BuildContext context) {
    final bill = widget.payment;
    final receipt = widget.receipt;
    final method = _methods[_selectedIndex];
    final isDetails = widget.stage == _billDetails;
    final isConfirmation = widget.stage == _billConfirmation;

    final priceCents = (bill.amount * 100).round();
    final feeCents = huraamj(priceCents);
    final price = '\$ ${(priceCents / 100).toStringAsFixed(2)}';
    final fee = '\$ ${(feeCents / 100).toStringAsFixed(2)}';
    final total = '\$ ${((priceCents + feeCents) / 100).toStringAsFixed(2)}';

    final dates = MaterialLocalizations.of(context);
    // Эхний дэлгэцэд төлөх ёстой өдрийг, баримтад зарлага бүртгэсэн өдрийг харуулна.
    final date = dates.formatShortDate(receipt?.date ?? bill.dueDate);
    final time = receipt == null
        ? ''
        : TimeOfDay.fromDateTime(receipt.date).format(context);
    final billIcon = CircleAvatar(
      radius: 32,
      backgroundColor: const Color(0xFFFAFAFA),
      child: Icon(
        bill.icon,
        size: 32,
        color: bill.iconKey == 'youtube' ? const Color(0xFFD92323) : AppColors.primary,
      ),
    );

    return _SheetShell(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              key: ValueKey(widget.stage),
              padding: const EdgeInsets.fromLTRB(26, 24, 26, 16),
              children: [
                if (isDetails) ...[
                  Row(
                    children: [
                      billIcon,
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bill.title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(date, style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                ] else if (isConfirmation) ...[
                  const SizedBox(height: 12),
                  Center(child: billIcon),
                  const SizedBox(height: 18),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'You will pay '),
                        TextSpan(
                          text: bill.title,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(
                          text: _selectedIndex == 0
                              ? '\nwith your debit card'
                              : '\nwith your wallet',
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19, height: 1.35),
                  ),
                  const SizedBox(height: 34),
                ] else if (receipt != null) ...[
                  const Text(
                    'Амжилттай төлөгдлөө',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    bill.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  const Icon(Icons.check_circle, size: 32, color: AppColors.primary),
                  const SizedBox(height: 12),
                  Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Гүйлгээний дэлгэрэнгүй',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      trailing: Icon(_showDetails ? Icons.expand_less : Icons.expand_more),
                      onTap: () => setState(() => _showDetails = !_showDetails),
                    ),
                  ),
                  if (_showDetails) ...[
                    _infoRow('Төлбөрийн хэрэгсэл', method),
                    _infoRow('Төлөв', 'Хийгдсэн', valueColor: AppColors.primary),
                    _infoRow('Цаг', time),
                    _infoRow('Огноо', date),
                    _infoRow(
                      'Гүйлгээний дугаар',
                      receipt.id,
                      trailing: IconButton(
                        tooltip: 'Гүйлгээний дугаар хуулах',
                        icon: const Icon(Icons.copy, size: 18, color: AppColors.primary),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: receipt.id));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Гүйлгээний дугаарыг хууллаа.')),
                          );
                        },
                      ),
                    ),
                    const Divider(),
                  ],
                ],

                _infoRow('Үнэ', price),
                _infoRow('Хураамж', fee),
                const Divider(height: 22),
                _infoRow('Нийт', total, bold: true),

                if (isDetails) ...[
                  const SizedBox(height: 26),
                  const Text(
                    'Төлбөрийн хэрэгслээ сонго',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _methods.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: i == _selectedIndex
                            ? const Color(0xFFE9F3F2)
                            : const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          minTileHeight: 72,
                          selected: i == _selectedIndex,
                          selectedColor: AppColors.primary,
                          textColor: Colors.grey.shade700,
                          iconColor: Colors.grey.shade700,
                          leading: CircleAvatar(
                            backgroundColor: Colors.white,
                            child: Icon(
                              i == 0 ? Icons.credit_card : Icons.account_balance_wallet,
                              color: i == _selectedIndex
                                  ? AppColors.primary
                                  : Colors.grey,
                            ),
                          ),
                          title: Text(
                            _methods[i],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: Icon(
                            i == _selectedIndex
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                          ),
                          onTap: () => setState(() => _selectedIndex = i),
                        ),
                      ),
                    ),
                ] else if (receipt != null) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: QrImageView(
                      data: receipt.id,
                      size: 104,
                      backgroundColor: Colors.white,
                      semanticsLabel: 'Гүйлгээний дугаарын QR код',
                    ),
                  ),
                ],
              ],
            ),
          ),

          Padding(
            padding: EdgeInsets.fromLTRB(
              receipt == null ? 24 : 44,
              8,
              receipt == null ? 24 : 44,
              14,
            ),
            child: receipt == null
                ? _FilledButton(
                    label: isDetails ? 'Төлөх' : 'Баталгаажуулах',
                    busy: widget.busy,
                    onTap: isDetails
                        ? widget.onDone
                        : () => widget.onConfirm(feeCents, method),
                  )
                : _OutlineButton(
                    label: 'Share Receipt',
                    busy: false,
                    onTap: () async {
                      final text = [
                        'Төлбөрийн баримт — ${bill.title}',
                        'Төлөв: Хийгдсэн',
                        'Төлбөрийн хэрэгсэл: $method',
                        'Огноо: $date, $time',
                        'Гүйлгээний дугаар: ${receipt.id}',
                        'Үнэ: $price',
                        'Хураамж: $fee',
                        'Нийт: $total',
                      ].join('\n');
                      // Android-ын хуваалцах цэсийг Flutter-ийн platform сувгаар нээнэ.
                      try {
                        await SystemChannels.platform.invokeMethod<void>(
                          'Share.invoke',
                          text,
                        );
                      } catch (_) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Баримт хуваалцах цэсийг нээж чадсангүй.'),
                          ),
                        );
                      }
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
    Widget? trailing,
  }) {
    final weight = bold ? FontWeight.bold : FontWeight.normal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade700, fontWeight: weight),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: trailing == null ? null : 1,
              overflow: trailing == null ? null : TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16, color: valueColor, fontWeight: weight),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}


class _ChargeView extends StatefulWidget {
  final WalletService wallet;
  final int tab;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onDone;

  const _ChargeView({
    required this.wallet,
    required this.tab,
    required this.onTabChanged,
    required this.onDone,
  });

  @override
  State<_ChargeView> createState() => _ChargeViewState();
}

class _AccountOption {
  final String title;
  final String subtitle;
  final IconData icon;
  const _AccountOption(this.title, this.subtitle, this.icon);
}

class _ChargeViewState extends State<_ChargeView> {
  static const _accounts = [
    _AccountOption('Bank Link', 'Connect your bank\naccount to deposit & fund',Icons.account_balance),
    _AccountOption('Microdeposits', 'Connect bank in 5-7 days',Icons.monetization_on),
    _AccountOption('Paypal', 'Connect you paypal account', Icons.paypal),
  ];

  final _name = TextEditingController();
  final _number = TextEditingController();
  final _cvc = TextEditingController();
  final _expiry = TextEditingController();
  final _value = TextEditingController();

  int _account = 0;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _cvc.dispose();
    _expiry.dispose();
    _value.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _sendCard() async {
    if (_name.text.trim().isEmpty || _number.text.trim().isEmpty || _number.text.trim().length!=16) {
      _snack('Картын нэр, дугаараа зөв бөглөнө үү');
      return;
    }
    if (_expiry.text.trim().length!=4) {
      _snack('4 тоо оруулна уу');
      return;
    }
    final int? YEAR= int.tryParse(_expiry.text.trim().substring(0,2));
    final int? MONTH= int.tryParse(_expiry.text.trim().substring(4-2));
    if (YEAR==null || MONTH==null) {
      _snack('хоосон талбар байж болохгүй');
      return;
    }
    if(MONTH<1 || MONTH>12){
      _snack('MM дээр боломжийн утга оруул');
      return;
    }
    final expYEAR= 2000 + YEAR;
    final now = DateTime.now();
    final currentYear = now.year;
    final currentMonth = now.month;

    if (currentYear>expYEAR) {
      _snack('Хугацаа нь дууссан байна');
      return;
    }else if(currentYear==expYEAR && currentMonth>MONTH){
      _snack('Хугацаа дууссан байна');
      return;
    }
    if (_cvc.text.trim().length!=3) {
      _snack('CVC 3 оронтой байх ёстой');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.wallet.addCard(
        holderName: _name.text.trim(),
        cardNumber: _number.text.trim(),
        cvc: _cvc.text.trim(),
        expiry: _expiry.text.trim(),
        value: _value.text.trim(),
      );
      if (!mounted) return;
      _snack('Карт хадгалагдлаа');
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      _snack('Хадгалахад алдаа гарлаа: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _linkAccount() async {
    setState(() => _busy = true);
    try {
      await widget.wallet.linkAccount(_accounts[_account].title);
      if (!mounted) return;
      _snack('Холбогдлоо, +\$1000 орлого нэмэгдлээ');
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      _snack('Холбоход алдаа гарлаа: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12, color: Colors.grey),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 24, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(
          children: [
            _SegmentedTabs(
              labels: const ['Картууд', 'Аккаунт'],
              selectedIndex: widget.tab,
              onChanged: widget.onTabChanged,
            ),
            const SizedBox(height: 20),
            if (widget.tab == 0) ..._cardTab() else ..._accountTab(),
          ],
        ),
      ),
    );
  }

  List<Widget> _cardTab() {
    return [
      AnimatedBuilder(
        animation: Listenable.merge([_name, _number, _expiry]),
        builder: (context, _) => _CardPreview(
          number: _number.text,
          name: _name.text,
          expiry: _expiry.text,
        ),
      ),
      const SizedBox(height: 16),
      const Align(
        alignment: Alignment.centerLeft,
        child: Text('Картны мэдээлэлээ нэмэх',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      ),
      const SizedBox(height: 14),
      TextField(controller: _name, decoration: _dec('КАРТ ДЭЭРХ НЭР')),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _number,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _dec('КАРТЫН ДУГААР'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextField(
              controller: _cvc,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _dec('CVC'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
                controller: _expiry,
                decoration: _dec('YY/MM')),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextField(
              controller: _value,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: _dec('Value \$'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      _OutlineButton(
          label: 'ИЛГЭЭХ', busy: _busy, onTap: _busy ? null : _sendCard),
    ];
  }

  List<Widget> _accountTab() {
    return [
      for (var i = 0; i < _accounts.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: GestureDetector(
            onTap: () => setState(() => _account = i),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: i == _account ? const Color(0xFFE3F0EE) : _tileBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Icon(_accounts[i].icon,
                        color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_accounts[i].title,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary)),
                        const SizedBox(height: 2),
                        Text(_accounts[i].subtitle,
                            style: const TextStyle(
                                fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                  ),
                  if (i == _account)
                    const Icon(Icons.check_circle,
                        color: AppColors.primary, size: 24),
                ],
              ),
            ),
          ),
        ),
      const SizedBox(height: 24),
      _OutlineButton(
          label: 'ДАРААХ', busy: _busy, onTap: _busy ? null : _linkAccount),
    ];
  }
}

class _CardPreview extends StatelessWidget {
  final String number;
  final String name;
  final String expiry;

  const _CardPreview({
    required this.number,
    required this.name,
    required this.expiry,
  });

  @override
  Widget build(BuildContext context) {
    final digits = number.padRight(16, '•');
    final grouped = [
      for (var i = 0; i < 16; i += 4) digits.substring(i, i + 4)
    ].join('   ');

    return Container(
      width: double.infinity,
      height: 170,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF3F9D8F), Color(0xFF1BB5A9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Debit Card',
                  style: TextStyle(color: Colors.white70, fontSize: 11)),
              Text('Mongol empire',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
            ],
          ),
          const Spacer(),
          Text(grouped,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name.isEmpty ? 'CARD HOLDER' : name.toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
              Text(expiry.isEmpty ? 'YY/MM' : expiry,
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

// Төлбөр нэмэх 

class _PayView extends StatefulWidget {
  final WalletService wallet;
  final VoidCallback onDone;

  const _PayView({required this.wallet, required this.onDone});

  @override
  State<_PayView> createState() => _PayViewState();
}

class _PayViewState extends State<_PayView> {
  late final Stream<List<ExpenseType>> _types =
      widget.wallet.watchExpenseTypes();
  final _amount = TextEditingController();
  ExpenseType? _selected;
  DateTime _date = DateTime.now();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
      widget.wallet.seedExpenseTypesIfEmpty();
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today, 
      lastDate: DateTime(2100),
    );
    if (picked != null && !picked.isBefore(today)) {
      setState(() => _date = picked);
    }
  }
  Future<void> _submit() async {
    final type = _selected;
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    if (type == null) {
      _snack('Гүйлгээний нэрээ сонгоно уу');
      return;
    }
    if (amount == null || !(amount * 100).isFinite || amount < 0.005) {
      _snack('Үнийн дүнг зөв оруулна уу');
      return;
    }

    setState(() => _busy = true);
    try {
      await widget.wallet.addPending(PendingPayment(
        id: '',
        title: type.title,
        amount: amount,
        dueDate: _date,
        iconKey: type.iconKey,
      ));
      if (!mounted) return;
      _snack('${type.title} хүлээгдэж буй гүйлгээнд нэмэгдлээ');
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      _snack('Хадгалахад алдаа гарлаа: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 18),
        child: Text(text,
            style: const TextStyle(
                fontSize: 11, color: Colors.grey, letterSpacing: 0.5)),
      );

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 10, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('ГҮЙЛГЭЭНИЙ НЭР'),
            StreamBuilder<List<ExpenseType>>(
              stream: _types,
              builder: (context, snapshot) {
                final types = snapshot.data ?? const <ExpenseType>[];
                return DropdownButtonFormField<String>(
                  value: _selected?.id,
                  hint: const Text('Сонгоно уу'),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  items: [
                    for (final t in types)
                      DropdownMenuItem(
                        value: t.id,
                        child: Row(
                          children: [
                            Icon(t.icon, color: AppColors.primary, size: 20),
                            const SizedBox(width: 10),
                            Text(t.title),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(
                      () => _selected = types.firstWhere((t) => t.id == id)),
                );
              },
            ),
            _label('ҮНИЙН ДҮН'),
            TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                prefixText: '\$ ',
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
            _label('ОГНОО'),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(formatDate(_date)),
                    const Icon(Icons.calendar_today,
                        size: 18, color: Colors.grey),
                  ],
                ),
              ),
            ),
            _label('ТӨЛБӨР'),
            InkWell(
              onTap: _busy ? null : _submit,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: _busy
                    ? const Center(
                        child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2)))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_circle,
                              size: 20, color: Color(0xFF555555)),
                          SizedBox(width: 8),
                          Text('Төлбөр нэмэх',
                              style: TextStyle(
                                  fontSize: 13, color: Color(0xFF555555))),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetShell extends StatelessWidget {
  final Widget child;
  const _SheetShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: child,
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onTap;

  const _OutlineButton({
    required this.label,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.primary),
          shape: const StadiumBorder(),
        ),
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Text(label,
                style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1)),
      ),
    );
  }
}

class _FilledButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onTap;

  const _FilledButton({required this.label, required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF65AAA3), AppColors.primary],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x33438883), blurRadius: 12, offset: Offset(0, 5)),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: busy ? null : onTap,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
          ),
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(
                  label,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
        ),
      ),
    );
  }
}

// ======================= Top bar =======================

class _WalletTopBar extends StatelessWidget {
  final String title;
  final bool hasUnreadNotifications;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onBack;

  final Widget? trailing;

  const _WalletTopBar({
    required this.title,
    required this.hasUnreadNotifications,
    this.onNotificationTap,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: 44,
              child: onBack == null
                  ? null
                  : IconButton(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      icon: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white, size: 20),
                      onPressed: onBack,
                    ),
            ),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            trailing ?? Material(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onNotificationTap,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.notifications_outlined,
                            color: Colors.white, size: 24),
                        if (hasUnreadNotifications)
                          Positioned(
                            top: 1,
                            right: 1,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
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

// ======================= Нэмэх / Төлбөр товч =======================

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 1),
            ),
            child: Icon(icon, color: AppColors.primary, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF444444)),
          ),
        ],
      ),
    );
  }
}

// ======================= Segmented tab =======================

class _SegmentedTabs extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _SegmentedTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F5F5),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final selected = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 40,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? const Color(0xFF2B2B2B)
                        : Colors.grey.shade600,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ======================= Мөрүүд =======================

class _TileIcon extends StatelessWidget {
  final IconData icon;

  const _TileIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: _tileBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: AppColors.primary, size: 22),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final TransactionItem item;
  const _TransactionRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final color = item.isIncome ? _green : _red;
    final sign = item.isIncome ? '+' : '-';
    final amountText = item.amount == item.amount.truncateToDouble()
        ? formatMoney(item.amount)
        : item.amount.toStringAsFixed(2);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _TileIcon(
            icon: item.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  formatDate(item.date),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          Text(
            '$sign \$$amountText',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingRow extends StatelessWidget {
  final PendingPayment payment;
  final VoidCallback? onPay;

  const _PendingRow({required this.payment, required this.onPay});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _TileIcon(icon: payment.icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  formatDate(payment.dueDate),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          Material(
            color: const Color(0xFFE8F4F3),
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onPay,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 22, vertical: 9),
                child: Text(
                  'Төлөх',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
