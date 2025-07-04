import 'package:flutter/material.dart';

import '../../models/edge.dart';
import 'balance_card.dart';

class BalancesPage extends StatefulWidget {
  final List<Edge> settlements;
  const BalancesPage({super.key, required this.settlements});

  @override
  State<BalancesPage> createState() => _BalancesPageState();
}

class _BalancesPageState extends State<BalancesPage> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Balances'),
      ),
      body: ListView.builder(
        itemCount: widget.settlements.length,
        itemBuilder: (context, index) {
          return BalanceCard(balanceItem: widget.settlements[index]);
        },
      ),
    );
  }
}
