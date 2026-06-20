/// DRF 标准分页响应包装：`{ count, next, previous, results }`。
class Paginated<T> {
  Paginated({
    required this.count,
    required this.next,
    required this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<T> results;

  bool get hasNext => next != null && next!.isNotEmpty;

  factory Paginated.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    final rawResults = (json['results'] as List<dynamic>? ?? const []);
    return Paginated<T>(
      count: json['count'] as int? ?? rawResults.length,
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results: rawResults
          .whereType<Map<String, dynamic>>()
          .map(fromItem)
          .toList(growable: false),
    );
  }

  /// 兼容部分接口直接返回数组（非分页）的情况。
  factory Paginated.fromList(
    List<dynamic> list,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    final results = list
        .whereType<Map<String, dynamic>>()
        .map(fromItem)
        .toList(growable: false);
    return Paginated<T>(
      count: results.length,
      next: null,
      previous: null,
      results: results,
    );
  }

  /// 自动判断响应体是分页对象还是裸数组。
  factory Paginated.fromAny(
    dynamic data,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    if (data is Map<String, dynamic> && data.containsKey('results')) {
      return Paginated.fromJson(data, fromItem);
    }
    if (data is List) {
      return Paginated.fromList(data, fromItem);
    }
    return Paginated<T>(count: 0, next: null, previous: null, results: const []);
  }
}
