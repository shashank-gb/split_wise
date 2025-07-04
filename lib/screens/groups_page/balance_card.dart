import 'package:flutter/material.dart';

import '../../models/edge.dart';

class BalanceCard extends StatefulWidget {
  final Edge balanceItem;
  const BalanceCard({super.key, required this.balanceItem});

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard> {

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue,
              child: Text(
                widget.balanceItem.from[0],
                style: const TextStyle(color: Colors.white),
              ),
            ),
            title: _buildTitleText(),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleText() {
    if (widget.balanceItem.isSettled) {
      return Text(
        '${widget.balanceItem.from} is settled up',
        style: const TextStyle(color: Colors.grey),
      );
    } else {
      return Text(
        '${widget.balanceItem.from} owes ${widget.balanceItem.to} ₹${widget.balanceItem.amount}',
        style: const TextStyle(color: Colors.red),
      );
    }
  }
}
