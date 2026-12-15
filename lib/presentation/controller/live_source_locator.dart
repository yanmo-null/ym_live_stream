import 'package:ym_live_stream/contract/live_models.dart';
import 'package:ym_live_stream/contract/live_source.dart';
import 'package:ym_live_stream/mock/mock_live_source.dart';














class LiveSourceLocator {
  LiveSourceLocator._();

  
  static final Map<LIVE_SITE_E, LiveSource> _mockCache = {};

  static LiveSource of(LIVE_SITE_E site) =>
      LiveSourceRegistry.find(site) ?? _mockCache.putIfAbsent(site, () => MockLiveSource(site));
}
