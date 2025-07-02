class Edge {
  final String from;
  final String to;
  final double amount;

  Edge({
    required this.from,
    required this.to,
    required this.amount
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is Edge &&
              runtimeType == other.runtimeType &&
              from == other.from &&
              to == other.to &&
              amount == other.amount;

  @override
  int get hashCode => from.hashCode ^ to.hashCode ^ amount.hashCode;

  @override
  String toString() => 'Edge(from: $from, to: $to, amount: $amount)';
}
