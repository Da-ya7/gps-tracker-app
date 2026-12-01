import 'package:flutter_map/flutter_map.dart';

/// Single-world EPSG:3857 CRS that disables horizontal world replication.
///
/// Prevents multi-world layer loops (such as `PolylineLayer`'s
/// `workAcrossWorlds` under Flutter Web DDC) from iterating across repeated
/// worlds and throwing infinite-loop assertions during paint and hit testing.
class SingleWorldEpsg3857 extends Epsg3857 {
  const SingleWorldEpsg3857();

  @override
  bool get replicatesWorldLongitude => false;
}
