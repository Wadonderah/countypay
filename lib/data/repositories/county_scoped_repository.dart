import '../../core/exceptions/county_access_denied_exception.dart';

/// Base class for all repositories that must enforce county-level data isolation.
///
/// Every repository subclass carries the authenticated user's [countyId] and
/// can call [assertSameCounty] to reject access to resources that belong to a
/// different county.
abstract class CountyScopedRepository {
  final String countyId;

  const CountyScopedRepository({required this.countyId});

  /// Throws [CountyAccessDeniedException] when [resourceCountyId] differs from
  /// the repository's [countyId].
  void assertSameCounty(String resourceCountyId) {
    if (resourceCountyId != countyId) {
      throw CountyAccessDeniedException(
        requestedCountyId: resourceCountyId,
        userCountyId: countyId,
      );
    }
  }
}
