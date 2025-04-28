import 'dart:async';

import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../Widgets/text-styles.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/store_porvider.dart';

class NearMe extends StatefulWidget {
  const NearMe({super.key});

  @override
  _NearMeState createState() => _NearMeState();
}

class _NearMeState extends State<NearMe> {
  final Completer<GoogleMapController> _controller = Completer();
  final TextEditingController _searchController = TextEditingController();
  final _markerNotifier =
      ValueNotifier<BitmapDescriptor>(BitmapDescriptor.defaultMarker);
  final _initialCameraPosition = const CameraPosition(
    target: LatLng(29.9712422, 31.2740701),
    zoom: 14.4746,
  );

  @override
  void initState() {
    super.initState();
    _initializeMap();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _markerNotifier.dispose();
    super.dispose();
  }

  Future<void> _initializeMap() async {
    await _loadMarkerIcon();
    await _moveToInitialLocation();
    StoreProvider().getLocationPro();
  }

  Future<void> _loadMarkerIcon() async {
    final icon = await BitmapDescriptor.fromAssetImage(
      const ImageConfiguration(
        devicePixelRatio: CropAspectRatios.original,
        size: Size(50, 50),
      ),
      "assets/icon-192.png",
    );
    _markerNotifier.value = icon;
  }

  Future<void> _moveToInitialLocation() async {
    if (!_controller.isCompleted) return;

    final lat = await ReadCache.getDouble(key: "lat") ?? 29.9712422;
    final lng = await ReadCache.getDouble(key: "lng") ?? 31.2740701;

    final controller = await _controller.future;
    final position = CameraPosition(
      target: LatLng(lat, lng),
      tilt: 20,
      bearing: 20,
      zoom: 14.4746,
    );

    await controller.moveCamera(CameraUpdate.newCameraPosition(position));
  }

  Widget _buildMap(QuerySnapshot snapshot, Set<Marker> markers) {
    return GoogleMap(
      mapType: MapType.normal,
      initialCameraPosition: _initialCameraPosition,
      zoomControlsEnabled: false,
      compassEnabled: true,
      myLocationEnabled: true,
      markers: markers,
      onMapCreated: (controller) => _controller.complete(controller),
    );
  }

  Widget _buildStoresList(QuerySnapshot snapshot) {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: snapshot.docs.length,
        itemBuilder: (context, index) => _buildStoreCard(snapshot.docs[index]),
      ),
    );
  }

  Widget _buildStoreCard(DocumentSnapshot doc) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: SizedBox(
        width: 250,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ListTile(
            onTap: () => _moveToStore(doc),
            title: Text(
              doc["businessName"],
              style: const TextStyle(fontSize: 17, color: appBarColor),
            ),
            leading: _buildStoreImage(doc["photoUrl"]),
            subtitle: Text(
              doc["categories"],
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoreImage(String url) {
    return ExtendedImage.network(
      url,
      shape: BoxShape.rectangle,
      fit: BoxFit.fitHeight,
      borderRadius: BorderRadius.circular(10),
      height: ResponsiveValue(
        context,
        defaultValue: 60.0,
        conditionalValues: [
          const Condition.smallerThan(
            name: DESKTOP,
            value: 30.0,
          ),
        ],
      ).value,
      width: ResponsiveValue(
        context,
        defaultValue: 60.0,
        conditionalValues: [
          const Condition.smallerThan(
            name: DESKTOP,
            value: 30.0,
          ),
        ],
      ).value,
    );
  }

  Future<void> _moveToStore(DocumentSnapshot doc) async {
    final controller = await _controller.future;
    final storeLocation = CameraPosition(
      target: LatLng(
        doc['latitude'],
        doc['longitude'],
      ),
      tilt: 45,
      bearing: 90,
      zoom: 20,
    );

    await controller.moveCamera(
      CameraUpdate.newCameraPosition(storeLocation),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildSearchAppBar(),
      body: Consumer(
        builder: (context, ref, _) {
          final storesMap = ref.watch(storeMap);

          return storesMap.when(
            data: (snapshot) => Column(
              children: [
                Expanded(child: _buildMap(snapshot, {})),
                _buildStoresList(snapshot),
              ],
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Text("Error"),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildSearchAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      leadingWidth: MediaQuery.of(context).size.width,
      toolbarHeight: 50,
      leading: TextField(
        controller: _searchController,
        cursorColor: appBarColor,
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          hintText: 'Search Products...',
          prefixIcon: const Icon(Icons.search_outlined),
          suffixIcon: IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () => _searchController.clear(),
          ),
          filled: true,
        ),
      ),
    );
  }
}
