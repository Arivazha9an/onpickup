// lib/screens/parcel/s2_where_to_sheet.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:onpick/Parcel/view/parcelModel.dart';
import 'package:onpick/Parcel/view/routeConfirm.dart';
import 'package:onpick/utils/toast.dart';

import '../../const/colors.dart';
import '../../const/themes.dart';
import '../../network/api_services.dart';
import '../controller/parcelController.dart';
import 'dropOffMapScreen.dart';

// ── Replace with your actual Google Places API key ──────────────────────────
const _kGoogleApiKey = ApiServices.googleMapsApiKey;

class WhereToBottomSheet extends StatefulWidget {
  const WhereToBottomSheet({super.key});

  @override
  State<WhereToBottomSheet> createState() => _WhereToBottomSheetState();
}

class _WhereToBottomSheetState extends State<WhereToBottomSheet> {
  final _searchCtrl = TextEditingController();
  final _isSearching = false.obs;
  final _isLoadingSuggestions = false.obs;

  List<_PlaceSuggestion> _suggestions = [];

  final ParcelController ctrl = Get.find<ParcelController>();

  // Debounce timer
  DateTime _lastTyped = DateTime.now();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Google Places Autocomplete ────────────────────────────────────────────

  Future<void> _search(String query) async {
    if (query.trim().length < 2) {
      setState(() => _suggestions = []);
      return;
    }

    _lastTyped = DateTime.now();
    final typed = _lastTyped;

    // Debounce: wait 400ms before firing
    await Future.delayed(const Duration(milliseconds: 400));
    if (typed != _lastTyped) return; // user typed more, skip this round

    _isLoadingSuggestions.value = true;

    try {
      // Bias results near current driver location if available
      final loc = ctrl.currentLocation.value;
      final locationBias = loc != null
          ? '&location=${loc.latitude},${loc.longitude}&radius=50000'
          : '';

      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json'
            '?input=${Uri.encodeComponent(query)}'
            '&key=$_kGoogleApiKey'
            '&language=en'
            '$locationBias',
      );

      final response = await http.get(url);
      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final predictions = data['predictions'] as List? ?? [];

        setState(() {
          _suggestions = predictions
              .map((p) => _PlaceSuggestion(
            placeId:     p['place_id'] ?? '',
            mainText:    p['structured_formatting']?['main_text'] ?? p['description'] ?? '',
            secondaryText: p['structured_formatting']?['secondary_text'] ?? '',
            fullText:    p['description'] ?? '',
          ))
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Places autocomplete error: $e');
    } finally {
      _isLoadingSuggestions.value = false;
    }
  }

  // ── Get lat/lng from Place ID ─────────────────────────────────────────────

  Future<void> _selectSuggestion(_PlaceSuggestion suggestion) async {
    _isSearching.value = true;

    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json'
            '?place_id=${suggestion.placeId}'
            '&fields=geometry,formatted_address,name'
            '&key=$_kGoogleApiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = data['result'];
        final lat = result?['geometry']?['location']?['lat'];
        final lng = result?['geometry']?['location']?['lng'];
        final address = result?['formatted_address'] ?? suggestion.fullText;
        final name    = result?['name'] ?? suggestion.mainText;

        if (lat != null && lng != null) {
          // Build a LatLng — adjust to your LatLng type
          final latLng = LatLng(lat.toDouble(), lng.toDouble());

          final loc = ParcelLocation(
            address:      address,
            shortAddress: name,
            latLng:       latLng,
          );

          ctrl.setDropoff(loc);
          if (mounted) Navigator.pop(context);
          Get.to(() => const RouteConfirmScreen());
          return;
        }
      }

      // Fallback: use existing geocoder in controller
      final loc = await ctrl.searchAndSelectLocation(suggestion.fullText);
      if (loc != null) {
        ctrl.setDropoff(loc);
        if (mounted) Navigator.pop(context);
        Get.to(() => const RouteConfirmScreen());
      } else {
        showAppToast('Error, Could not find location. Try again.');
      }
    } catch (e) {
      debugPrint('Place details error: $e');
      showAppToast('Error, Could not find location. Try again.');
    } finally {
      _isSearching.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final sh = MediaQuery.of(context).size.height;

    return SafeArea(
      child: Container(
        height: sh * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [

            /// HANDLE
            const SizedBox(height: 12),

            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: kParcelDivider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            const SizedBox(height: 20),

            /// TITLE
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Where to send?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: kParcelText1,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            /// PICKUP LOCATION
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Obx(
                    () => _LocationRow(
                  dot: kPrimaryColor,
                  text: ctrl.pickupAddress.value.isEmpty
                      ? 'Pickup location'
                      : ctrl.pickupAddress.value,
                  isPickup: true,
                ),
              ),
            ),

            const SizedBox(height: 4),

            const Padding(
              padding: EdgeInsets.only(left: 29),
              child: SizedBox(
                height: 20,
                child: VerticalDivider(
                  color: kParcelDivider,
                  thickness: 1.5,
                ),
              ),
            ),

            /// SEARCH ROW
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [

                  /// RED DOT
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: kDropRed,
                      shape: BoxShape.circle,
                    ),
                  ),

                  const SizedBox(width: 12),

                  /// SEARCH FIELD
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      onChanged: (value) {
                        setState(() {});
                        _search(value);
                      },
                      decoration: const InputDecoration(
                        hintText: 'Search drop-off location',
                        hintStyle: TextStyle(
                          color: kParcelText2,
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kParcelText1,
                      ),
                    ),
                  ),

                  /// CLEAR BUTTON
                  if (_searchCtrl.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchCtrl.clear();

                        setState(() {
                          _suggestions = [];
                        });
                      },
                      child: const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(
                          Icons.close,
                          color: kParcelText2,
                          size: 18,
                        ),
                      ),
                    ),

                  const SizedBox(width: 8),

                  /// MAP BUTTON
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      Get.to(() => const DropoffMapScreen());
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: kParcelBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.map_outlined,
                        color: kParcelPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            /// LOADING BAR
            Obx(
                  () => _isLoadingSuggestions.value
                  ? LinearProgressIndicator(
                minHeight: 2,
                color: kParcelPrimary,
                backgroundColor:
                kParcelPrimary.withOpacity(0.1),
              )
                  : const Divider(
                color: kParcelDivider,
                height: 1,
              ),
            ),

            const SizedBox(height: 12),

            /// CURRENT LOCATION TILE
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: kParcelPrimary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.my_location,
                  color: kParcelPrimary,
                  size: 20,
                ),
              ),

              title: const Text(
                'My current location',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: kParcelText1,
                ),
              ),

              subtitle: SizedBox(
                width: double.infinity,
                child: Obx(
                      () => Text(
                    ctrl.mapPinnedAddress.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kParcelText2,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),

              onTap: () async {
                final loc = ParcelLocation(
                  address: ctrl.mapPinnedAddress.value,
                  shortAddress:
                  ctrl.mapPinnedAddress.value
                      .split(',')
                      .first,
                  latLng: ctrl.currentLocation.value,
                );

                ctrl.setDropoff(loc);

                Navigator.pop(context);

                Get.to(() => const RouteConfirmScreen());
              },
            ),

            const Divider(
              color: kParcelDivider,
              height: 1,
            ),

            const SizedBox(height: 8),

            /// SUGGESTIONS
            Expanded(
              child: Builder(
                builder: (_) {

                  /// LOADING
                  if (_isLoadingSuggestions.value &&
                      _suggestions.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: kParcelPrimary,
                      ),
                    );
                  }

                  /// LIST
                  if (_suggestions.isNotEmpty) {
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _suggestions.length,

                      separatorBuilder: (_, __) => Divider(
                        color: kParcelDivider,
                        height: 1,
                        indent: 68,
                      ),

                      itemBuilder: (_, i) {

                        final s = _suggestions[i];

                        return ListTile(

                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: kParcelBackground,
                              borderRadius:
                              BorderRadius.circular(10),
                            ),

                            child: Obx(
                                  () => _isSearching.value
                                  ? const Padding(
                                padding: EdgeInsets.all(10),
                                child:
                                CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: kParcelPrimary,
                                ),
                              )
                                  : const Icon(
                                Icons.location_on_outlined,
                                color: kParcelText2,
                                size: 20,
                              ),
                            ),
                          ),

                          title: Text(
                            s.mainText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: kParcelText1,
                            ),
                          ),

                          subtitle: s.secondaryText.isNotEmpty
                              ? Text(
                            s.secondaryText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: kParcelText2,
                              fontSize: 12,
                            ),
                          )
                              : null,

                          onTap: () => _selectSuggestion(s),
                        );
                      },
                    );
                  }

                  /// EMPTY STATE
                  return _EmptySearchState(
                    hasQuery:
                    _searchCtrl.text.trim().isNotEmpty,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty / No-results state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptySearchState extends StatelessWidget {
  final bool hasQuery;
  const _EmptySearchState({required this.hasQuery});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasQuery ? Icons.location_off_outlined : Icons.search,
            size:  52,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            hasQuery
                ? 'No locations found'
                : 'Search for a drop-off location',
            style: TextStyle(
              fontSize:   14,
              color:      Colors.grey.shade400,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (hasQuery) ...[
            const SizedBox(height: 6),
            Text(
              'Try a different search term',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Place suggestion model
// ─────────────────────────────────────────────────────────────────────────────

class _PlaceSuggestion {
  final String placeId;
  final String mainText;
  final String secondaryText;
  final String fullText;

  const _PlaceSuggestion({
    required this.placeId,
    required this.mainText,
    required this.secondaryText,
    required this.fullText,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Location Row
// ─────────────────────────────────────────────────────────────────────────────

class _LocationRow extends StatelessWidget {
  final Color  dot;
  final String text;
  final bool   isPickup;

  const _LocationRow({
    required this.dot,
    required this.text,
    required this.isPickup,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width:  10,
          height: 10,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize:   14,
              fontWeight: FontWeight.w600,
              color: isPickup ? kParcelText1 : kParcelText2,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}