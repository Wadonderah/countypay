/// Thrown when a user attempts to access data belonging to a different county.
class CountyAccessDeniedException implements Exception {
  final String requestedCountyId;
  final String userCountyId;

  const CountyAccessDeniedException({
    required this.requestedCountyId,
    required this.userCountyId,
  });

  @override
  String toString() =>
      'CountyAccessDeniedException: User county "$userCountyId" cannot access county "$requestedCountyId" data.';
}
