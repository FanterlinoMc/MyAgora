import 'package:cache_manager/cache_manager.dart';
import 'package:flutter/material.dart';

class CacheProvider with ChangeNotifier {
  late dynamic _routeId = '';
  late dynamic _subRoute = '';
  late dynamic _collectionName = '';
  late dynamic _userId = '';
  late dynamic _dcoId = '';
  late dynamic _randomString = '';
  late dynamic _randomMap = '';
  late dynamic _city = '';

  late dynamic _uid = '';
  late dynamic _name = '';

  late dynamic _photoUrl = '';
  late dynamic _roomId = '';
  late dynamic _senderId = '';
  late double _lat = 0;
  late double _lng = 0;
  late bool? _isMe = false;
  late String? _language = '';

  // Filter properties
  late dynamic _selectedCategory = 'all';
  late dynamic _searchQuery = '';
  late dynamic _priceRange = '';
  late dynamic _location = '';

  dynamic get routeId => _routeId;
  dynamic get subRoute => _subRoute;
  dynamic get collectionName => _collectionName;
  dynamic get userId => _userId;
  dynamic get dcoId => _dcoId;
  dynamic get randomString => _randomString;
  dynamic get randomMap => _randomMap;
  dynamic get city => _city;

  dynamic get uid => _uid;
  dynamic get name => _name;
  dynamic get photoUrl => _photoUrl;

  dynamic get roomId => _roomId;
  dynamic get senderId => _senderId;
  double get lat => _lat = 29.9712422;
  double get lng => _lng = 31.2740701;
  bool? get isMe => _isMe!;
  String? get language => _language!;

  // Filter getters
  dynamic get selectedCategory => _selectedCategory;
  dynamic get searchQuery => _searchQuery;
  dynamic get priceRange => _priceRange;
  dynamic get location => _location;

  chanageRouterId(dynamic value) {
    _routeId = value;
    notifyListeners();
    // Save to persistent storage
    routeSates();
  }

  chanagecity(dynamic value) {
    _city = value;
    notifyListeners();
  }

  chanagesubRouterId(dynamic value) {
    _subRoute = value;
    notifyListeners();
  }

  chanageCollectionName(dynamic value) {
    _collectionName = value;
    notifyListeners();
  }

  chanageUserId(dynamic value) {
    _userId = value;
    notifyListeners();
  }

  chanageDocId(dynamic value) {
    _dcoId = value;
    notifyListeners();
  }

  chanageRandomString(dynamic value) {
    _randomString = value;
    notifyListeners();
  }

  chanageUid(dynamic value) {
    _uid = value;
    notifyListeners();
  }

  chanageName(dynamic value) {
    _name = value;
    notifyListeners();
  }

  chanagePhotoUrl(dynamic value) {
    _photoUrl = value;
    notifyListeners();
  }

  chanageRoomId(dynamic value) {
    _roomId = value;
    notifyListeners();
  }

  chanageSenderId(dynamic value) {
    _senderId = value;
    notifyListeners();
  }

  chanageIsMe(bool value) {
    _isMe = value;
    notifyListeners();
  }

  chanageRandomMap(String value) {
    _randomMap = value;
    notifyListeners();
  }

  chanageLat(double value) {
    _lat = value;
    notifyListeners();
  }

  chanageLng(double value) {
    _lng = value;
    notifyListeners();
  }

  chanageLanguage(String value) {
    _language = value;
    notifyListeners();
  }

  // Filter methods
  chanageSelectedCategory(dynamic value) {
    _selectedCategory = value;
    notifyListeners();
  }

  chanageSearchQuery(dynamic value) {
    _searchQuery = value;
    notifyListeners();
  }

  chanagePriceRange(dynamic value) {
    _priceRange = value;
    notifyListeners();
  }

  chanageLocation(dynamic value) {
    _location = value;
    notifyListeners();
  }

  Future routeSates() async {
    WriteCache.setString(key: 'routeId', value: _routeId);
    WriteCache.setString(key: 'subRouteId', value: _subRoute);
    WriteCache.setString(key: 'collectionId', value: _collectionName);
    WriteCache.setString(key: 'userId', value: _userId);
    WriteCache.setString(key: 'docId', value: _dcoId);
    WriteCache.setString(key: 'randomString', value: _randomString);
    WriteCache.setString(key: 'randomMap', value: _randomMap);

    WriteCache.setString(key: 'name', value: _name);
    WriteCache.setString(key: 'city', value: _city);

    WriteCache.setString(key: 'photoUrl', value: _photoUrl);

    WriteCache.setString(key: 'roomId', value: _roomId);
    WriteCache.setString(key: 'senderId', value: _senderId);
    WriteCache.setString(key: 'uid', value: _uid);
    WriteCache.setDouble(key: 'lat', value: _lat);
    WriteCache.setDouble(key: 'lng', value: _lng);
    WriteCache.setBool(key: 'isMe', value: _isMe!);
    WriteCache.setString(key: 'language', value: _language!);

    // Save filter states
    WriteCache.setString(key: 'selectedCategory', value: _selectedCategory);
    WriteCache.setString(key: 'searchQuery', value: _searchQuery);
    WriteCache.setString(key: 'priceRange', value: _priceRange);
    WriteCache.setString(key: 'location', value: _location);

    // var crouteSate = ClowdRouterModel(
    //   routerId: _routeId,
    //   subRouter: _subRoute,
    // );

    //firestoreService.routerSate(crouteSate);
  }

  /// Load saved route state from cache on app startup
  Future<void> loadRouteSates() async {
    _routeId = await ReadCache.getString(key: 'routeId') ?? '';
    _subRoute = await ReadCache.getString(key: 'subRouteId') ?? '';
    _collectionName = await ReadCache.getString(key: 'collectionId') ?? '';
    _userId = await ReadCache.getString(key: 'userId') ?? '';
    _dcoId = await ReadCache.getString(key: 'docId') ?? '';
    _randomString = await ReadCache.getString(key: 'randomString') ?? '';
    _randomMap = await ReadCache.getString(key: 'randomMap') ?? '';
    _name = await ReadCache.getString(key: 'name') ?? '';
    _city = await ReadCache.getString(key: 'city') ?? '';
    _photoUrl = await ReadCache.getString(key: 'photoUrl') ?? '';
    _roomId = await ReadCache.getString(key: 'roomId') ?? '';
    _senderId = await ReadCache.getString(key: 'senderId') ?? '';
    _uid = await ReadCache.getString(key: 'uid') ?? '';
    _lat = await ReadCache.getDouble(key: 'lat') ?? 29.9712422;
    _lng = await ReadCache.getDouble(key: 'lng') ?? 31.2740701;
    _isMe = await ReadCache.getBool(key: 'isMe') ?? false;
    _language = await ReadCache.getString(key: 'language') ?? '';

    // Load filter states
    _selectedCategory =
        await ReadCache.getString(key: 'selectedCategory') ?? 'all';
    _searchQuery = await ReadCache.getString(key: 'searchQuery') ?? '';
    _priceRange = await ReadCache.getString(key: 'priceRange') ?? '';
    _location = await ReadCache.getString(key: 'location') ?? '';

    notifyListeners();
  }
}
